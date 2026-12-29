{
  self,
  pkgs,
  inputs,
}:
let
  inherit (pkgs) lib;
  defaults = inputs.dictionary.terraform.esxi;

  loadSecrets = names: ''
    secrets=$(${lib.getExe pkgs.sops} decrypt --output-type json ${self}/secrets/terraform.yaml)
    for name in ${toString names}; do
      value=$(${lib.getExe pkgs.jq} -er --arg name "$name" '.[$name]' <<< "$secrets") || {
        echo "$name is missing from secrets/terraform.yaml" >&2
        exit 1
      }
      export "$name=$value"
    done
    unset secrets value
  '';

  vsphereSecrets = [
    "VSPHERE_SERVER"
    "VSPHERE_USER"
    "VSPHERE_PASSWORD"
  ];

  mkVm =
    name: nixos:
    let
      vm = nixos.config.garden.vm or { enable = false; };
      tfConfig = inputs.terranix.lib.terranixConfiguration {
        inherit (pkgs.stdenv.hostPlatform) system;
        modules = [ (import ./config.nix { inherit name vm; }) ];
      };
      mkApp = command: {
        type = "app";
        program = toString (
          pkgs.writeShellScript "terraform-vm-${name}-${command}" ''
            set -euo pipefail
            if [ ! -f flake.nix ]; then
              echo "You should run this from flake directory. Try running 'cd \$FLAKE'" >&2
              exit 1
            fi
            ${loadSecrets (vsphereSecrets ++ [ "CONSUL_HTTP_TOKEN" ])}

            # a directory per machine, terraform remembers the backend in it
            dir=.terraform/vmware/${lib.escapeShellArg name}
            mkdir -p "$dir"
            install -m 644 ${tfConfig} "$dir/config.tf.json"
            terraform -chdir="$dir" init -input=false >&2
            exec terraform -chdir="$dir" ${command} "$@"
          ''
        );
      };
    in
    if !vm.enable then
      throw "${name} is not a virtual machine, set garden.vm.enable for it"
    else
      mkApp ""
      // lib.genAttrs [
        "init"
        "plan"
        "apply"
        "destroy"
        "validate"
        "state"
        "output"
      ] mkApp;
in
{
  terraformVm = lib.mapAttrs mkVm self.nixosConfigurations // {
    type = "app";
    program = toString (
      pkgs.writeShellScript "terraform-vm" ''
        set -euo pipefail
        echo "usage: nix run .#terraformVm.<host> -- <terraform command>" >&2
        exit 1
      ''
    );
  };

  uploadIso = {
    type = "app";
    program = toString (
      pkgs.writeShellScript "upload-iso" ''
        set -euo pipefail
        ${loadSecrets vsphereSecrets}
        export GOVC_URL="$VSPHERE_SERVER" GOVC_USERNAME="$VSPHERE_USER" GOVC_PASSWORD="$VSPHERE_PASSWORD"
        export GOVC_INSECURE=1 GOVC_DATACENTER=${lib.escapeShellArg defaults.datacenter}
        export GOVC_DATASTORE=${lib.escapeShellArg defaults.iso.datastore}

        ${lib.getExe pkgs.govc} datastore.mkdir -p ${lib.escapeShellArg (dirOf defaults.iso.path)}
        ${lib.getExe pkgs.govc} datastore.upload "$1" ${lib.escapeShellArg defaults.iso.path}
      ''
    );
  };
}
