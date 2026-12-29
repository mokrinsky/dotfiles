{
  lib,
  pkgs,
  self,
  config,
  inputs,
  ...
}:
let
  inherit (lib.modules) mkIf mkDefault mkMerge;
  inherit (lib) concatStringsSep mapAttrsToList optional;
  inherit (lib.options) mkOption;
  inherit (lib) types;
  inherit (self.lib) mkServiceOption mkSecret;

  cfg = config.garden.services.nginx;
  hostname = config.system.name;
  osConfig = config;

  sniEnabled = cfg.sniProxy != { };
  listenAddrs = [ "0.0.0.0" ] ++ optional config.networking.enableIPv6 "[::]";
in
{
  options = {
    # TODO: maybe it's a good idea to just commit it to upstream module, dunno...
    services.nginx.virtualHosts = mkOption {
      type = types.attrsOf (
        types.submodule (
          { config, name, ... }:
          {
            freeformType = types.attrsOf types.anything;

            options = {
              cloudflare = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Disable direct access to service and instead use cloudflare client certificate.";
              };

              sslVerifyClient = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Verify ssl client certificate.";
              };

              sslClientCertificate = lib.mkOption {
                type = types.nullOr types.path;
                default = null;
                example = "/var/host.cert";
                description = "Path to client SSL certificate.";
              };
            };

            config = lib.mkMerge [
              {
                # stream can't share UDP/TCP 443 nicely with http quic listeners, so no HTTP/3 behind the SNI router
                quic = mkDefault (!sniEnabled);
                forceSSL = mkDefault true;
                enableACME = mkDefault true;

                extraConfig = lib.mkBefore ''
                  vhost_traffic_status_filter_by_set_key $status $server_name;
                  access_log /var/log/nginx/${name}.access.log;
                  error_log /var/log/nginx/${name}.error.log warn;
                  add_header 'Referrer-Policy' 'origin-when-cross-origin';
                  add_header X-Frame-Options "SAMEORIGIN" always;
                  add_header X-Content-Type-Options nosniff;
                '';
              }
              (lib.mkIf config.cloudflare {
                sslCertificate = lib.mkForce osConfig.sops.secrets.origin.path;
                sslCertificateKey = lib.mkForce osConfig.sops.secrets.origin-key.path;
                sslClientCertificate = lib.mkForce osConfig.sops.secrets.root.path;
                sslVerifyClient = true;
                extraConfig = ''
                  set_real_ip_from 0.0.0.0/0;
                  set_real_ip_from ::/0;
                  real_ip_header CF-Connecting-IP;
                '';
              })
              (lib.mkIf config.sslVerifyClient {
                extraConfig = ''
                  ssl_verify_client on;
                '';
              })
              (lib.mkIf (config.sslClientCertificate != null) {
                extraConfig = ''
                  ssl_client_certificate ${config.sslClientCertificate};
                '';
              })
              (lib.mkIf (config.quic && config.forceSSL && !config.cloudflare) {
                extraConfig = ''
                  add_header Alt-Svc 'h3=":443"; ma=86400' always;
                '';
              })
            ];
          }
        )
      );
    };

    garden.services.nginx =
      mkServiceOption "nginx" {
        domain = "mokrinsky.com";
      }
      // {
        sniProxy = mkOption {
          type = types.attrsOf types.str;
          default = { };
          example = {
            "vpn.example.com" = "127.0.0.1:8443";
          };
          description = ''
            SNI -> upstream map for raw TCP passthrough on :443 (nginx stream + ssl_preread).
            Non-empty value moves http vhosts to 127.0.0.1:${cfg.sniBackendPort}; upstreams receive PROXY protocol.
          '';
        };
        sniBackendPort = mkOption {
          type = types.int;
          default = 4443;
          description = "Default port to listen for servers behind sniProxy";
        };
      };
  };

  config = mkMerge [
    { networking = { inherit (cfg) domain; }; }

    (mkIf cfg.enable {
      users.users.nginx.extraGroups = [ "acme" ];

      sops = {
        secrets = {
          root = mkSecret {
            inherit hostname;
            key = "cloudflare/root.crt";
            file = "nginx";
            mode = "0444";
          };
          origin = mkSecret {
            inherit hostname;
            key = "cloudflare/origin.crt";
            file = "nginx";
            mode = "0444";
          };
          origin-key = mkSecret {
            inherit hostname;
            key = "cloudflare/origin.key";
            file = "nginx";
            mode = "0444";
          };
        };
      };

      services.firewalld = {
        zones.nixos-fw-default.services = [ "nginx" ];
        services.nginx = {
          version = config.services.nginx.package.meta.name;
          description = config.services.nginx.package.meta.description;
          ports = [
            {
              port = 80;
              protocol = "tcp";
            }
            {
              port = 443;
              protocol = "tcp";
            }
            {
              port = 443;
              protocol = "udp";
            }
          ];
        };
      };

      services.nginx = {
        enable = true;
        statusPage = true;
        logError = "/var/log/nginx/error.log warn";

        additionalModules = with pkgs.nginxModules; [
          vts
          fancyindex
        ];

        commonHttpConfig = ''
          vhost_traffic_status_zone;
        '';

        recommendedTlsSettings = true;
        recommendedBrotliSettings = true;
        recommendedOptimisation = true;
        recommendedGzipSettings = true;
        recommendedProxySettings = true;

        sslProtocols = "TLSv1.3";

        defaultListen = mkIf sniEnabled (
          map (addr: {
            inherit addr;
            port = 80;
            ssl = false;
          }) listenAddrs
          ++ [
            {
              addr = "127.0.0.1";
              port = cfg.sniBackendPort;
              ssl = true;
              proxyProtocol = true;
            }
          ]
        );

        appendHttpConfig = mkIf sniEnabled ''
          set_real_ip_from 127.0.0.1;
          real_ip_header proxy_protocol;
        '';

        streamConfig = mkIf sniEnabled ''
          map $ssl_preread_server_name $sni_upstream {
            ${concatStringsSep "\n    " (mapAttrsToList (sni: up: "${sni} ${up};") cfg.sniProxy)}
            default 127.0.0.1:${toString cfg.sniBackendPort};
          }

          server {
            ${concatStringsSep "\n    " (map (a: "listen ${a}:443;") listenAddrs)}
            ssl_preread on;
            proxy_pass $sni_upstream;
            proxy_protocol on;
          }
        '';

        # undo the the changes we made to `services.nginx.virtualHosts`
        virtualHosts.localhost = {
          listen =
            map
              (addr: {
                inherit addr;
                port = 80;
              })
              (
                [ "127.0.0.1" ]
                ++
                  optional config.garden.system.networking.tailscale.enable
                    inputs.dictionary."${hostname}".tailscale
              );
          forceSSL = false;
          enableACME = false;
          extraConfig = ''
            vhost_traffic_status off;
            location = / {
                return 404;
            }
            location /status {
                vhost_traffic_status_display;
                vhost_traffic_status_display_format html;
            }
          '';
        };

        virtualHosts."_" = mkIf (!sniEnabled) {
          default = true;
          reuseport = true;
          rejectSSL = true;
          forceSSL = false;
          enableACME = false;
          extraConfig = lib.mkForce "";
        };
      };
    })
  ];
}
