{
  lib,
  self,
  config,
  ...
}:
let
  inherit (lib.modules) mkIf mkForce;
  inherit (self.lib) mkServiceOption mkNginxProxyOption mkSecret;

  hostname = config.system.name;
  inherit (config.garden.services) tuwunel hookshot;
  inherit (config.services.matrix-tuwunel.settings) global;
in
{
  options.garden.services = {
    tuwunel =
      mkServiceOption "tuwunel" {
        port = 6167;
        domain = "mokrinsky.com";
      }
      // {
        nginx = mkNginxProxyOption "tuwunel" "matrix.mokrinsky.com";
      };

    # runs on top of tuwunel, does nothing without it
    hookshot = mkServiceOption "hookshot" { port = 9000; };
  };

  config = mkIf tuwunel.enable {
    sops = mkIf hookshot.enable {
      secrets = lib.genAttrs' [ "as_token" "hs_token" ] (
        key:
        lib.nameValuePair "hookshot_${key}" (mkSecret {
          inherit hostname key;
          file = "hookshot";
        })
      );

      templates = {
        # tuwunel and hookshot read the same file
        "hookshot-registration.yml" = {
          content = builtins.toJSON {
            id = "Hooker";
            url = "http://${hookshot.host}:${toString config.services.matrix-hookshot.settings.bridge.port}";
            as_token = config.sops.placeholder.hookshot_as_token;
            hs_token = config.sops.placeholder.hookshot_hs_token;
            sender_localpart = "hooker";
            rate_limited = false;
            namespaces = {
              users = [ ];
              aliases = [ ];
              rooms = [ ];
            };
          };
          restartUnits = [
            "tuwunel.service"
            "matrix-hookshot.service"
          ];
        };

        "hookshot.yml" = {
          content = builtins.toJSON config.services.matrix-hookshot.settings;
          restartUnits = [ "matrix-hookshot.service" ];
        };
      };
    };

    systemd.services = mkIf hookshot.enable {
      tuwunel.serviceConfig.LoadCredential = "hookshot.yml:${
        config.sops.templates."hookshot-registration.yml".path
      }";

      matrix-hookshot.serviceConfig = {
        # upstream runs it as root, with the config in the store
        DynamicUser = true;
        StateDirectory = "matrix-hookshot";
        LoadCredential = [
          "config.yml:${config.sops.templates."hookshot.yml".path}"
          "registration.yml:${config.services.matrix-hookshot.registrationFile}"
        ];
        ExecStart = mkForce "${lib.getExe config.services.matrix-hookshot.package} %d/config.yml %d/registration.yml";
      };
    };

    services = {
      matrix-tuwunel = {
        enable = true;
        settings.global = {
          server_name = tuwunel.domain;
          address = [ tuwunel.host ];
          port = [ tuwunel.port ];
          http.ip_source = mkIf tuwunel.nginx.enable "rightmost_x_forwarded_for";

          well_known = {
            client = "https://${tuwunel.nginx.domain}";
            server = "${tuwunel.nginx.domain}:443";
          };

          appservice_dir = mkIf hookshot.enable "/run/credentials/tuwunel.service";
        };
      };

      matrix-hookshot = mkIf hookshot.enable {
        enable = true;
        registrationFile = config.sops.templates."hookshot-registration.yml".path;
        serviceDependencies = [ "tuwunel.service" ];
        settings = {
          bridge = {
            inherit (tuwunel) domain;
            url = "http://${tuwunel.host}:${toString tuwunel.port}";
            mediaUrl = "https://${tuwunel.nginx.domain}";
            port = 9993;
            bindAddress = hookshot.host;
          };
          permissions = [
            {
              actor = "@yumi:${tuwunel.domain}";
              services = [
                {
                  service = "*";
                  level = "admin";
                }
              ];
            }
          ];
          listeners = [
            {
              inherit (hookshot) port;
              bindAddress = hookshot.host;
              resources = [ "webhooks" ];
            }
          ];
          feeds = {
            enabled = true;
            pollIntervalSeconds = 600;
          };
          generic = {
            enabled = true;
            urlPrefix = "https://${tuwunel.nginx.domain}/_hookshot/webhook";
            allowJsTransformationFunctions = true;
          };
        };
      };

      nginx.virtualHosts.${tuwunel.nginx.domain} = mkIf tuwunel.nginx.enable {
        enableACME = false;
        cloudflare = true;
        extraConfig = "client_max_body_size ${toString global.max_request_size};";
        locations = {
          "/".proxyPass = "http://${tuwunel.host}:${toString tuwunel.port}";

          # "~ ^/_hook/(![\\w.:-]+)$" = {
          #   proxyPass = "http://${tuwunel.host}:${toString tuwunel.port}/_matrix/client/v3/rooms/$1/send/m.room.message/$request_id";
          #   extraConfig = "proxy_method PUT;";
          # };

          "/_hookshot/" = mkIf hookshot.enable {
            proxyPass = "http://${hookshot.host}:${toString hookshot.port}/";
          };
        };
      };
    };
  };
}
