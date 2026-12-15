{ inputs, config, ... }: {
  services.syncthing = {
    inherit (config.garden.profiles.workstation) enable;
    settings = {
      devices = {
        cup = {
          id = inputs.dictionary.various.syncthing_id;
          addresses = [ "tcp://${inputs.dictionary.cup.ens3}:22000" ];
          autoAcceptFolders = true;
        };
      };
      folders = {
        "${config.home.homeDirectory}/orgmode" = {
          id = "gknsz-dum7n";
          devices = [ "cup" ];
          label = "orgmode";
        };
      };
    };
  };
}
