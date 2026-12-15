{
  lib,
  self,
  pkgs,
  config,
  ...
}:
let
  inherit (lib)
    mkIf
    mkOption
    mkEnableOption
    types
    ;
  inherit (self.lib) mkSecret;

  hostname = config.system.name;
  cfg = config.garden.system.networking.xray;
in
{
  options.garden.system.networking.xray = {
    enable = mkEnableOption "xRay VPN" // {
      default = false;
      defaultText = "false";
    };

    port = mkOption {
      type = types.int;
      default = 8443;
      description = "Port for xray to listen";
    };

    domain = mkOption {
      type = types.str;
      default = "${config.networking.hostName}.kolya.it";
      defaultText = "\${networking.hostName}.kolya.it";
      description = "Domain used as Reality SNI; nginx serves a real site with an ACME cert for it as the fallback.";
    };
  };

  config = mkIf cfg.enable {
    garden.packages = { inherit (pkgs) xray; };

    garden.services.nginx.sniProxy.${cfg.domain} = "127.0.0.1:${toString cfg.port}";

    services.nginx.virtualHosts.${cfg.domain} = {
      root = pkgs.writeTextDir "index.html" ''
        <!DOCTYPE html>
        <html><head><meta charset="utf-8"><title>${cfg.domain}</title></head>
        <body><p>Nothing to see here.</p></body></html>
      '';
    };

    sops.secrets = {
      "privateKey" = mkSecret {
        inherit hostname;
        file = "xray";
      };
      "clients" = mkSecret {
        inherit hostname;
        file = "xray";
      };
      "shortIds" = mkSecret {
        inherit hostname;
        file = "xray";
      };
    };

    sops.templates."xray.json" = {
      content =
        builtins.replaceStrings
          [ ''"@XRAY_CLIENTS@"'' ''"@XRAY_SHORT_IDS@"'' ]
          [
            config.sops.placeholder."clients"
            config.sops.placeholder."shortIds"
          ]
          (
            builtins.toJSON {
              log = {
                access = "";
                error = "";
                loglevel = "warning";
                dnsLog = false;
              };

              routing = {
                domainStrategy = "AsIs";
                rules = [
                  {
                    type = "field";
                    outboundTag = "blocked";
                    ip = [ "geoip:private" ];
                  }
                  {
                    type = "field";
                    outboundTag = "blocked";
                    protocol = [ "bittorrent" ];
                  }
                ];
              };

              inbounds = [
                {
                  inherit (cfg) port;
                  tag = "vless-xhttp";
                  listen = "127.0.0.1";
                  protocol = "vless";
                  settings = {
                    clients = "@XRAY_CLIENTS@";
                    decryption = "none";
                  };
                  streamSettings = {
                    network = "xhttp";
                    xhttpSettings.path = "/admin";
                    sockopt.acceptProxyProtocol = true;
                    security = "reality";
                    realitySettings = {
                      dest = "127.0.0.1:${toString config.garden.services.nginx.sniBackendPort}";
                      xver = 1;
                      serverNames = [ cfg.domain ];
                      privateKey = config.sops.placeholder."privateKey";
                      shortIds = "@XRAY_SHORT_IDS@";
                    };
                  };
                  sniffing = {
                    enabled = true;
                    destOverride = [
                      "http"
                      "tls"
                      "quic"
                    ];
                    routeOnly = true;
                  };
                }
              ];

              outbounds = [
                {
                  tag = "direct";
                  protocol = "freedom";
                  streamSettings.sockopt.domainStrategy = "UseIPv4";
                }
                {
                  tag = "blocked";
                  protocol = "blackhole";
                }
              ];

            }
          );
      restartUnits = [ "xray.service" ];
    };

    services.xray = {
      enable = true;
      settingsFile = config.sops.templates."xray.json".path;
    };
  };
}
