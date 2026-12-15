{
  inputs,
  config,
  lib,
  ...
}:
lib.mkIf config.garden.profiles.workstation.enable {
  sops.secrets.wgPrivateKey = {
    sopsFile = "${inputs.self}/secrets/millia.yaml";
    path = "${config.xdg.configHome}/wgPrivateKey";
  };

  programs.wireguard.interfaces = {
    gw-msk = {
      privateKeyFile = config.sops.secrets.wgPrivateKey.path;
      address = [ "192.168.253.4/32" ];
      dns = [
        "8.8.8.8"
        "8.8.4.4"
      ];
      peers = [
        {
          allowedIPs = [
            "10.0.0.0/8"
            "172.16.0.0/12"
            "192.168.0.0/16"
            "198.18.0.0/15"
          ];
          endpoint = "195.2.75.89:8213";
          publicKey = "AKKo6pFle1Bt4+Tss5mjXvpOXq/PWzl5gtEKflmtGyU=";
        }
      ];
    };
  };
}
