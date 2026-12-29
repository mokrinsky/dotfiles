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
  cfg = config.garden.services.rustfs;
in
{
  options.garden.services.rustfs = mkServiceOption "rustfs" { } // {
    nginx = mkNginxProxyOption "rustfs" "s3.kolya.it";
  };

  config = mkIf cfg.enable {
    sops.secrets.rustfs = mkSecret {
      inherit hostname;
      file = "rustfs";
      key = "env";
    };

    services.rustfs = {
      enable = true;
      environmentFile = config.sops.secrets.rustfs.path;
    };

    services.nginx.virtualHosts = mkIf cfg.nginx.enable {
      ${cfg.nginx.domain} = {
        extraConfig = ''
          ignore_invalid_headers off;
          client_max_body_size 0;
          proxy_buffering off;
          proxy_request_buffering off;
          proxy_connect_timeout 300;
          chunked_transfer_encoding off;
        '';
        locations."/" = {
          proxyPass = "http://127.0.0.1:9001";
          proxyWebsockets = true;
          extraConfig = ''
            real_ip_header X-Real-IP;
          '';
        };
        locations."/api" = {
          proxyPass = "http://127.0.0.1:9000";
          extraConfig = ''
            proxy_set_header Connection "";
          '';
        };
      };
    };
  };
}
