{
  lib,
  self,
  config,
  ...
}:
let
  inherit (lib.modules) mkIf;
  inherit (self.lib) mkSecret;
  inherit (lib) mkOption types;
  hostname = config.system.name;
in
{
  options = {
    security.acme.certs = mkOption {
      type = types.attrsOf (
        types.submodule (cfg: {
          freeformType = types.attrsOf types.anything;

          config = {
            dnsProvider = "cloudflare";
            credentialFiles = {
              CF_DNS_API_TOKEN_FILE = config.sops.secrets."lego-${cfg.config.dnsProvider}".path;
            };
            webroot = null;
          };
        })
      );
    };
  };

  config = mkIf config.garden.services.nginx.enable {
    sops.secrets = {
      lego-cloudflare = mkSecret {
        inherit hostname;
        file = "nginx";
        key = "cloudflare/apiToken";
        owner = "nginx";
        group = "nginx";
      };
    };

    security.acme = {
      acceptTerms = true;
      defaults.email = "me@mokrinsky.com";
    };
  };
}
