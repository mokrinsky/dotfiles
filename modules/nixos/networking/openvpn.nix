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
  options.garden.services = {
    openvpn = {
      enable = lib.mkEnableOption "OpenVPN server";
      port = lib.mkOption {
        type = lib.types.port;
        default = 1194;
        description = "Port on which openvpn will listen.";
      };
      mode = lib.mkOption {
        type = lib.types.enum [
          "client"
          "server"
        ];
        default = "client";
        description = "We're either running openvpn server or we connect to one.";
      };
    };
    wireguard = {
      enable = lib.mkEnableOption "WireGuard VPN server";
      port = lib.mkOption {
        type = lib.types.port;
        default = 8213;
        description = "Port on which wireguard will listen.";
      };
    };
  };

  config = lib.mkIf config.garden.services.openvpn.enable {
    sops = {
      secrets = {
        ca = mkSecret {
          inherit hostname;
          path = "/etc/openvpn/ca.crt";
          key = "ca.crt";
          file = "openvpn";
        };
        ovpn-config = mkSecret {
          inherit hostname;
          file = "openvpn";
          key = "config";
        };
      }
      // (lib.optionalAttrs (config.garden.services.openvpn.mode == "server") {
        server-crt = mkSecret {
          inherit hostname;
          path = "/etc/openvpn/server.crt";
          key = "server.crt";
          file = "openvpn";
        };
        server-key = mkSecret {
          inherit hostname;
          path = "/etc/openvpn/server.key";
          key = "server.key";
          file = "openvpn";
        };
        dh2048 = mkSecret {
          inherit hostname;
          path = "/etc/openvpn/dh2048.pem";
          key = "dh2048.pem";
          file = "openvpn";
        };
      })
      // (lib.optionalAttrs (config.garden.services.openvpn.mode == "client") {
        client-crt = mkSecret {
          inherit hostname;
          path = "/etc/openvpn/client.crt";
          key = "client.crt";
          file = "openvpn";
        };
        client-key = mkSecret {
          inherit hostname;
          path = "/etc/openvpn/client.key";
          key = "client.key";
          file = "openvpn";
        };
      })
      // (lib.optionalAttrs config.garden.services.wireguard.enable {
        wg = mkSecret {
          inherit hostname;
          key = "wg/privateKey"; # gitleaks:allow
          file = "wg";
        };
      });
    };
    services.openvpn.servers = {
      "${config.system.name}" = {
        config = "config ${config.sops.secrets.ovpn-config.path}";
      };
    };
    services.firewalld = {
      zones.local = {
        interfaces = [ "tap0" ];
      };
      zones.nixos-fw-default.services = [
        "wireguard"
        "openvpn"
      ];
      services = {
        wireguard = {
          version = pkgs.wireguard-tools.meta.name;
          description = pkgs.wireguard-tools.meta.description;
          ports = [
            {
              port = config.garden.services.wireguard.port;
              protocol = "udp";
            }
          ];
        };
        openvpn = {
          version = pkgs.openvpn.meta.name;
          description = pkgs.openvpn.meta.description;
          ports = [
            {
              port = config.garden.services.openvpn.port;
              protocol = "udp";
            }
          ];
        };
      };
    };
    networking = {
      wireguard = lib.mkIf config.garden.services.wireguard.enable {
        interfaces = {
          wg0 = {
            ips = [ "192.168.253.1/24" ];
            listenPort = config.garden.services.wireguard.port;
            privateKeyFile = config.sops.secrets.wg.path;
            peers = [
              {
                name = "mbp";
                publicKey = "hiiI52MWUxUOb9sWRugc/rMGCxrH+dBwN+WObqt4CEY=";
                allowedIPs = [ "192.168.253.4/32" ];
              }
            ];
          };
        };
      };
      nat = {
        enable = true;
        internalIPs = [
          "192.168.253.0/24"
          "192.168.255.0/24"
        ];
      };
    };
  };
}
