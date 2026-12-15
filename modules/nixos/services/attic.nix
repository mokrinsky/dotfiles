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
      };
      attic-db-hostname = mkSecret {
        inherit hostname;
        file = "attic";
        key = "db_hostname";
      };
      attic-db-password = mkSecret {
        inherit hostname;
        file = "attic";
        key = "db_password";
      };
    };

    # password is generated with `openssl rand -hex 32`, so it needs no URL escaping
    sops.templates."attic.env" = {
      content = ''
        ${config.sops.placeholder.attic-env}
        ATTIC_SERVER_DATABASE_URL=postgresql://attic:${config.sops.placeholder.attic-db-password}@${config.sops.placeholder.attic-db-hostname}:5432/attic
      '';
      restartUnits = [ "atticd.service" ];
    };

    systemd.services.atticd = mkIf config.garden.services.patroni.enable {
      after = [ "patroni.service" ];
      wants = [ "patroni.service" ];
    };

    services = {
      atticd = {
        enable = true;
        environmentFile = config.sops.templates."attic.env".path;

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
