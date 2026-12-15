{
  config,
  pkgs,
  ...
}:
{
  nix = {
    linux-builder = {
      inherit (config.garden.profiles.linux-builder) enable;
      package = pkgs.darwin.linux-builder-vz;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      ephemeral = true;
      # A module function, so `pkgs`/`lib` are the guest's (aarch64-linux), not the darwin host's.
      config =
        let
          hostPkgs = pkgs;
          hostNix = config.nix.package;
        in
        {
          pkgs,
          lib,
          modulesPath,
          ...
        }:
        {
          imports = [ "${modulesPath}/profiles/perlless.nix" ];
          hardware = {
            enableRedistributableFirmware = false;
            firmware = lib.mkForce [ ];
          };
          environment = {
            corePackages = lib.mkForce [ ];
            systemPackages = [ ];
            defaultPackages = [ ];
          };
          programs = {
            nano.enable = false;
            command-not-found.enable = false;
          };
          services.lvm.enable = false;
          boot = {
            kernelPackages = lib.mkOverride 500 pkgs.linuxPackages_latest;
            bcache.enable = false;
            kexec.enable = false;
          };
          networking.firewall.enable = false;
          fonts.fontconfig.enable = false;
          xdg = {
            mime.enable = false;
            icons.enable = false;
            sounds.enable = false;
            menus.enable = false;
          };
          system.disableInstallerTools = true;
          virtualisation = {
            darwin-builder.memorySize = 8 * 1024;
            cores = 4;
            host.pkgs = lib.mkForce (hostPkgs // { nix = hostNix; });
          };
          documentation = {
            man.enable = false;
            doc.enable = false;
            info.enable = false;
            nixos.enable = false;
          };
          users.users.builder.openssh.authorizedKeys.keys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEsg/AVpbazGX7Md5gctnTe0zNNVIl8ctnmOkXcdGXjs cardno:20_871_074"
          ];
          services.openssh.authorizedKeysFiles = lib.mkOverride 49 [
            "/run/builder-keys/%u_ed25519.pub"
            "/etc/ssh/authorized_keys.d/%u"
          ];
        };
    };
  };
}
