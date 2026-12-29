{ inputs, ... }:
{
  garden.services.consul = {
    retryJoin = with inputs.dictionary; [
      araragi.tailscale
      nadeko.tailscale
    ];
    retryJoinWan = with inputs.dictionary; [
      homelab_external.ens3
      araragi.ens3
      nadeko.ens3
    ];
  };

  home-manager.users.yumi = {
    garden.programs.defaults.shell = "bash";
  };

  services.nginx.virtualHosts = {
    "vpn.mokrinsky.com" = {
      enableACME = false;
      cloudflare = true;

      locations."/" = {
        extraConfig = ''
          rewrite ^/config(.*)$ $1 break;
        '';
        root = "/srv/vpn";
      };
    };
  };
}
