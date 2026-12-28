{
  lib,
  self,
  config,
  ...
}:
let
  inherit (lib.modules) mkIf;
  inherit (self.lib) mkServiceOption mkNginxProxyOption mkSecret;

  hostname = config.system.name;
  cfg = config.garden.services.attic;
in
{
  options.garden.services.attic =
    mkServiceOption "attic" {
      host = "127.0.0.1";
      port = 3003;
    }
    // {
      nginx = mkNginxProxyOption "attic" "cache.mokrinsky.com";
    };

  config = mkIf config.garden.services.attic.enable {
    sops.secrets = {
      attic-env = mkSecret {
        inherit hostname;
        file = "attic";
        key = "env";
        restartUnits = [ "atticd.service" ];
      };
    };

    systemd.services.atticd = mkIf config.garden.services.patroni.enable {
      after = [ "patroni.service" ];
      wants = [ "patroni.service" ];
    };

    services = {
      atticd = {
        enable = true;
        environmentFile = config.sops.secrets.attic-env.path;

        settings = {
          listen = "${cfg.host}:${toString cfg.port}";

          database = lib.mkForce { };

          storage = {
            bucket = "nix-cache";
            type = "s3";
            region = "auto";
            endpoint = "https://s3.kolya.it";
          };

          chunking = {
            nar-size-threshold = 65536;
            min-size = 16384;
            avg-size = 65536;
            max-size = 262144;
          };

          compression = {
            type = "zstd";
            level = 12;
          };

          garbage-collection.interval = "8 hours";
        };
      };

      nginx.virtualHosts.${cfg.nginx.domain} = mkIf cfg.nginx.enable {
        locations."/" = {
          proxyPass = "http://${cfg.host}:${toString cfg.port}";
          extraConfig = ''
            client_max_body_size 1G;
            proxy_request_buffering off;
            proxy_read_timeout 3600s;
          '';
        };
      };
    };
  };
}
