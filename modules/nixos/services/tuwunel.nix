{
  lib,
  self,
  config,
  ...
}:
let
  inherit (lib.modules) mkIf;
  inherit (self.lib) mkServiceOption mkNginxProxyOption;

  cfg = config.garden.services.tuwunel;
  inherit (config.services.matrix-tuwunel.settings) global;
in
{
  options.garden.services.tuwunel =
    mkServiceOption "tuwunel" {
      port = 6167;
      domain = "mokrinsky.com";
    }
    // {
      nginx = mkNginxProxyOption "tuwunel" "matrix.mokrinsky.com";
    };

  config = mkIf cfg.enable {
    services = {
      matrix-tuwunel = {
        enable = true;
        settings.global = {
          server_name = cfg.domain;
          address = [ cfg.host ];
          port = [ cfg.port ];
          http.ip_source = mkIf cfg.nginx.enable "rightmost_x_forwarded_for";

          well_known = {
            client = "https://${cfg.nginx.domain}";
            server = "${cfg.nginx.domain}:443";
          };
        };
      };

      nginx.virtualHosts.${cfg.nginx.domain} = mkIf cfg.nginx.enable {
        enableACME = false;
        cloudflare = true;
        extraConfig = "client_max_body_size ${toString global.max_request_size};";
        locations = {
          "/".proxyPass = "http://${cfg.host}:${toString cfg.port}";

          "~ ^/_hook/(![\\w.:-]+)$" = {
            proxyPass = "http://${cfg.host}:${toString cfg.port}/_matrix/client/v3/rooms/$1/send/m.room.message/$request_id";
            extraConfig = "proxy_method PUT;";
          };
        };
      };
    };
  };
}
