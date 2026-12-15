{
  lib,
  self,
  config,
  pkgs,
  inputs,
  ...
}:
let
  inherit (lib.modules) mkIf;
  inherit (self.lib) mkServiceOption mkSecret;

  cfg = config.garden.services.patroni;
  hostname = config.system.name;
  listenAddr =
    if config.garden.system.networking.tailscale.enable then
      inputs.dictionary."${hostname}".tailscale
    else
      "127.0.0.1";
in
{
  options.garden.services.patroni = mkServiceOption "patroni" { };

  config = mkIf cfg.enable {
    sops.secrets = {
      patroni_superuser = mkSecret {
        inherit hostname;
        key = "superuser";
        file = "patroni";
        owner = config.services.patroni.user;
      };
      patroni_rewind = mkSecret {
        inherit hostname;
        key = "rewind";
        file = "patroni";
        owner = config.services.patroni.user;
      };
      patroni_replication = mkSecret {
        inherit hostname;
        key = "replication";
        file = "patroni";
        owner = config.services.patroni.user;
      };
      patroni_consul = mkSecret {
        inherit hostname;
        key = "consul";
        file = "patroni";
        owner = config.services.patroni.user;
      };
      patroni_restapi = mkSecret {
        inherit hostname;
        key = "restapi";
        file = "patroni";
        owner = config.services.patroni.user;
      };
    };
    services = {
      patroni = {
        enable = true;
        postgresqlPackage = pkgs.postgresql_17;
        environmentFiles = {
          PATRONI_SUPERUSER_PASSWORD = config.sops.secrets.patroni_superuser.path;
          PATRONI_REWIND_PASSWORD = config.sops.secrets.patroni_rewind.path;
          PATRONI_REPLICATION_PASSWORD = config.sops.secrets.patroni_replication.path;
          PATRONI_RESTAPI_PASSWORD = config.sops.secrets.patroni_restapi.path;
          PATRONI_CONSUL_TOKEN = config.sops.secrets.patroni_consul.path;
        };
        settings = {
          scope = "postgres";
          namespace = "/nomad";
          consul = {
            url = "http://${listenAddr}:8500";
            register_service = true;
          };
          restapi = {
            listen = "${listenAddr}:8080";
            connect_address = "${listenAddr}:8080";
            authentication.username = "patrest"; # password comes from PATRONI_RESTAPI_PASSWORD
          };
          watchdog = {
            mode = "off";
          };
          postgresql = {
            listen = "${listenAddr}:5432";
            connect_address = "${listenAddr}:5432";
            pg_hba = [
              "local all all scram-sha-256"
              (mkIf config.garden.system.networking.tailscale.enable "host replication replicator 100.64.0.0/10 scram-sha-256")
              "host replication replicator 127.0.0.1/32 scram-sha-256"
              "host all all 0.0.0.0/0 scram-sha-256"
            ];
            use_pg_rewind = true;
            use_slots = true;
            authentication = {
              replication = {
                username = "replicator";
              };
              superuser = {
                username = "postgres";
              };
              rewind = {
                username = "postgres";
              };
            };
          };
          bootstrap = {
            dcs = {
              ttl = 30;
              loop_wait = 10;
              maximum_lag_on_failover = 1048576;
              postgresql = {
                use_pg_rewind = true;
                use_slots = true;
                parameters = {
                  archive_mode = "on";
                  wal_level = "hot_standby";
                  max_wal_senders = 10;
                  wal_keep_segments = 8;
                  archive_timeout = "1800s";
                  max_replication_slots = 5;
                  hot_standby = "on";
                  wal_log_hints = "on";
                  archive_command = "/bin/true";
                };
              };
            };
            initdb = [
              "encoding: UTF8"
              "data-checksums"
            ];
          };
        };
      };
    };

    # patroni listens on the tailscale IP, so wait until tailscale0 has it
    systemd.services.patroni = mkIf config.garden.system.networking.tailscale.enable {
      after = [ "tailscale-online.service" ];
      wants = [ "tailscale-online.service" ];
    };
  };
}
