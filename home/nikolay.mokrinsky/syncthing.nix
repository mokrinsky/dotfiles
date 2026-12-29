{ inputs, config, ... }: {
  services.syncthing = {
    inherit (config.garden.profiles.workstation) enable;
    settings = {
      devices = {
        araragi = {
          id = inputs.dictionary.various.syncthing_id;
          addresses = [ "tcp://${inputs.dictionary.araragi.ens3}:22000" ];
          autoAcceptFolders = true;
        };
      };
      folders = {
        "${config.home.homeDirectory}/orgmode" = {
          id = "gknsz-dum7n";
          devices = [ "araragi" ];
          label = "orgmode";
        };
      };
    };
  };
}
