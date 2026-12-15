{
  self,
  config,
  lib,
  ...
}:
let
  inherit (self.lib) mkSecret mkNginxProxyOption mkServiceOption;
  hostname = config.system.name;
  cfg = config.garden.services.consul;
in
{
  options.garden.services.consul =
    mkServiceOption "consul" {
      port = 8500;
    }
    // {
      enable = lib.mkEnableOption "Consul";
      nginx = mkNginxProxyOption "consul" "consul.mokrinsky.com";
      webUi = lib.mkEnableOption "Consul web UI" // {
        default = false;
      };
      server = lib.mkEnableOption "Run Consul in server mode" // {
        default = true;
      };
      retryJoin = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "List of addresses to join the Consul cluster.";
      };
      retryJoinWan = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "List of addresses to join the Consul cluster over WAN.";
      };
    };

  config = lib.mkIf config.garden.services.consul.enable {
    # consul binds and advertises on the tailscale IP, so wait until tailscale0 has it
    systemd.services.consul = lib.mkIf config.garden.system.networking.tailscale.enable {
      after = [ "tailscale-online.service" ];
      wants = [ "tailscale-online.service" ];
    };

    sops = {
      secrets = {
        consul-tokens = mkSecret {
          inherit hostname;
          key = "consul/tokens";
          file = "consul";
          mode = "0444";
          path = "/etc/consul.d/tokens.json";
        };
      };
    };

    services = {
      nginx.virtualHosts.${config.garden.services.consul.nginx.domain} =
        lib.mkIf config.garden.services.consul.nginx.enable
          {
            enableACME = false;
            cloudflare = true;
            locations."/".proxyPass = "http://127.0.0.1:${toString cfg.port}";
          };

      consul = {
        enable = true;
        webUi = config.garden.services.consul.webUi;
        extraConfig = {
          datacenter = "tailscale";
          primary_datacenter = "tailscale";
          node_name = config.system.name;
          auto_reload_config = true;
          client_addr = "0.0.0.0";
          server = config.garden.services.consul.server;
          bootstrap_expect = 2;

          bind_addr = "0.0.0.0";
          advertise_addr = "{{ GetPrivateInterfaces | include \"name\" \"tailscale0\" | include \"type\" \"IPv4\" | attr \"address\" }}";
          advertise_addr_wan = "{{ GetPublicInterfaces | include \"name\" \"ens3\" | include \"type\" \"IPv4\" | attr \"address\" }}";
          serf_lan = "{{ GetPrivateInterfaces | include \"name\" \"tailscale0\" | include \"type\" \"IPv4\" | attr \"address\" }}";
          serf_wan = "{{ GetPublicInterfaces | include \"name\" \"ens3\" | include \"type\" \"IPv4\" | attr \"address\" }}";

          # accept WAN gossip only from the peers we join
          serf_wan_allowed_cidrs = map (ip: "${ip}/32") config.garden.services.consul.retryJoinWan;

          retry_join = config.garden.services.consul.retryJoin;
          retry_join_wan = config.garden.services.consul.retryJoinWan;

          acl = {
            enabled = true;
            default_policy = "deny";
            down_policy = "extend-cache";
          };

          telemetry = {
            prometheus_retention_time = "5m";
            disable_hostname = true;
          };

          ports = {
            http = cfg.port;
          };
        };
        extraConfigFiles = [ config.sops.secrets.consul-tokens.path ];
      };

      firewalld = {
        zones.local.services = [ "consul" ];
        zones.nixos-fw-default.services = [ "consul-wan" ];
        services.consul-wan = {
          version = config.services.consul.package.meta.name;
          description = config.services.consul.package.meta.description;
          ports = [
            {
              port = 8302;
              protocol = "tcp";
            }
            {
              port = 8302;
              protocol = "udp";
            }
            {
              port = 8300;
              protocol = "tcp";
            }
          ];
        };
        services.consul = {
          version = config.services.consul.package.meta.name;
          description = config.services.consul.package.meta.description;
          ports = [
            {
              inherit (cfg) port;
              protocol = "tcp";
            }
            {
              port = 8600;
              protocol = "tcp";
            }
            {
              port = 8600;
              protocol = "udp";
            }
            {
              port = 8300;
              protocol = "tcp";
            }
            {
              port = 8301;
              protocol = "tcp";
            }
            {
              port = 8301;
              protocol = "udp";
            }
            {
              port = 8302;
              protocol = "tcp";
            }
            {
              port = 8302;
              protocol = "udp";
            }
          ];
        };
      };
    };
  };
}
