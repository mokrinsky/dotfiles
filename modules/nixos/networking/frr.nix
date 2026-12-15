{
  self,
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (self.lib) mkSecret;
  hostname = config.system.name;
in
{
  options.garden.services.frr.enable = lib.mkEnableOption "FRR routing daemon";

  config = lib.mkIf config.garden.services.frr.enable {
    sops = {
      secrets = {
        frr-config = mkSecret {
          inherit hostname;
          key = "frr/config";
          file = "frr";
          mode = "0444";
        };
      };
    };
    services.frr = {
      bgpd.enable = true;
      configFile = config.sops.secrets.frr-config.path;
    };
    services.firewalld = {
      zones.local.services = [ "frr" ];
      services.frr = {
        version = pkgs.frr.meta.name;
        description = pkgs.frr.meta.description;
        ports = [
          {
            port = 179;
            protocol = "tcp";
          }
        ];
      };
    };
  };
}
