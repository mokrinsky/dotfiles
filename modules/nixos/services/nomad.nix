{
  self,
  config,
  lib,
  ...
}:
let
  inherit (self.lib) mkSecret mkNginxProxyOption mkServiceOption;
  hostname = config.system.name;
  cfg = config.garden.services.nomad;
in
{
  options.garden.services.nomad =
    mkServiceOption "nomad" {
      port = 4646;
    }
    // {
      enable = lib.mkEnableOption "Nomad";
      nginx = mkNginxProxyOption "nomad" "nomad.mokrinsky.com";
      server = lib.mkEnableOption "Nomad in server mode (single-server cluster)";
      meta = lib.mkOption {
        type = lib.types.attrsOf lib.types.anything;
        default = { };
      };
    };

  config = lib.mkIf config.garden.services.nomad.enable {
    # nomad binds and advertises on the tailscale IP, so wait until tailscale0 has it
    systemd.services.nomad = lib.mkIf config.garden.system.networking.tailscale.enable {
      after = [ "tailscale-online.service" ];
      wants = [ "tailscale-online.service" ];
    };

    sops = {
      secrets = {
        nomad-tokens = mkSecret {
          inherit hostname;
          key = "consul/token";
          file = "nomad";
          mode = "0444";
          path = "/etc/nomad.d/token.json";
        };
      };
    };

    services = {
      nginx.virtualHosts.${config.garden.services.nomad.nginx.domain} =
        lib.mkIf config.garden.services.nomad.nginx.enable
          {
            enableACME = false;
            cloudflare = true;
            locations."/".proxyPass = "http://127.0.0.1:${toString cfg.port}";
          };

      nomad = {
        enable = true;
        settings = {
          bind_addr = "0.0.0.0";
          advertise = {
            http = "{{ GetPrivateInterfaces | include \"name\" \"tailscale0\" | include \"type\" \"IPv4\" | attr \"address\" }}";
            serf = "{{ GetPrivateInterfaces | include \"name\" \"tailscale0\" | include \"type\" \"IPv4\" | attr \"address\" }}";
            rpc = "{{ GetPrivateInterfaces | include \"name\" \"tailscale0\" | include \"type\" \"IPv4\" | attr \"address\" }}";
          };
          server = {
            enabled = config.garden.services.nomad.server;
          }
          // lib.optionalAttrs config.garden.services.nomad.server { bootstrap_expect = 1; };

          ports = {
            http = cfg.port;
          };

          client = {
            enabled = true;
            servers = [ "100.72.155.1" ];
            alloc_mounts_dir = "${config.services.nomad.settings.data_dir}/alloc_mounts";

            chroot_env = {
              "/bin" = "/bin";
              "/etc" = "/etc";
              "/lib" = "/lib";
              "/lib32" = "/lib32";
              "/lib64" = "/lib64";
              "/sbin" = "/sbin";
              "/usr" = "/usr";
            };

            host_network = {
              default = {
                cidr = "127.0.0.1/32";
              };

              openvpn = {
                cidr = "192.168.0.0/16";
                interface = "tap0";
              };

              tailscale = {
                cidr = "100.64.0.0/10";
                interface = "tailscale0";
              };

              external = {
                cidr = "0.0.0.0/0";
                interface = "ens3";
              };
            };

            host_volume = {
              "root-volume" = {
                path = "/";
                read_only = false;
              };
            };

            meta = config.garden.services.nomad.meta;
          };

          acl.enabled = true;
          audit.enabled = true;

          consul = {
            address = "{{ GetPrivateInterfaces | include \"name\" \"tailscale0\" | include \"type\" \"IPv4\" | attr \"address\" }}:8500";

            service_identity = {
              aud = [ "consul.io" ];
              ttl = "1h";
            };

            task_identity = {
              aud = [ "consul.io" ];
              ttl = "1h";
            };
          };

          vault = {
            enabled = true;
            address = "https://vault.mokrinsky.com";

            default_identity = {
              aud = [ "vault.io" ];
              ttl = "1h";
            };
          };

          plugin = {
            raw_exec.Config.enabled = true;
            docker.Config = [ { volumes.enabled = true; } ];
          };
        };

        extraSettingsPaths = [ config.sops.secrets.nomad-tokens.path ];
      };

      firewalld = {
        zones.local.services = [ "nomad" ];
        services.nomad = {
          version = config.services.nomad.package.meta.name;
          description = config.services.nomad.package.meta.description;
          ports = [
            {
              inherit (cfg) port;
              protocol = "tcp";
            }
          ];
        };
      };
    };
  };
}
