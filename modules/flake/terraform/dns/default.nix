{
  self,
  pkgs,
  inputs,
  ...
}:
let
  tfConfig =
    system:
    inputs.terranix.lib.terranixConfiguration {
      inherit system;
      modules = [
        (import ./config.nix { inherit inputs; })
      ];
    };
  mkApp = command: {
    type = "app";
    program = toString (
      pkgs.writeShellScript "tf" ''
        set -eu
        if [ ! -f "${self}/flake.nix" ] || [ ! -f "${self}/modules/flake/terraform/dns/zones.nix" ]; then
          echo -e "You should run this from flake directory. Try running 'cd $FLAKE'" >&2
          exit 1
        fi
        secret() {
          ${pkgs.sops}/bin/sops decrypt --extract "[\"$1\"]" ${self}/secrets/terraform.yaml
        }
        CLOUDFLARE_API_TOKEN=$(secret CLOUDFLARE_API_TOKEN)
        CONSUL_HTTP_TOKEN=$(secret CONSUL_HTTP_TOKEN)
        export CLOUDFLARE_API_TOKEN CONSUL_HTTP_TOKEN

        install -m 644 ${tfConfig pkgs.stdenv.hostPlatform.system} config.tf.json
        exec terraform ${command} "$@"
      ''
    );
  };
in
mkApp "" // pkgs.lib.genAttrs [ "init" "plan" "apply" "destroy" "validate" ] mkApp
