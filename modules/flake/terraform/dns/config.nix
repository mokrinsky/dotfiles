{ inputs, ... }: {
  imports = [
    ./zones.nix
  ];

  terraform = {
    required_providers.cloudflare.source = "cloudflare/cloudflare";
    backend.consul = {
      address = "consul.mokrinsky.com";
      scheme = "https";
      path = "terraform/cloudflare.tfstate";
      gzip = true;
    };
  };

  provider.cloudflare = { };

  inherit (inputs.dictionary.terraform) zones servers;
}
