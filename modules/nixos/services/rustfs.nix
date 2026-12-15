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
        '';
        locations."/" = {
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;

            real_ip_header X-Real-IP;

            proxy_connect_timeout 300;

            proxy_http_version 1.1;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";

            chunked_transfer_encoding off;

            proxy_pass http://127.0.0.1:9001;
          '';
        };
        locations."/api" = {
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;

            proxy_connect_timeout 300;
            proxy_http_version 1.1;
            proxy_set_header Connection "";
            chunked_transfer_encoding off;

            proxy_pass http://127.0.0.1:9000;
          '';
        };
      };
    };
  };
}
