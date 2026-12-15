{ config, lib, ... }:
lib.mkIf config.garden.profiles.workstation.enable {
  sops = {
    secrets = {
      ansibleCfg.path = "${config.xdg.configHome}/ansible.cfg";
    };
  };

  programs.pyenv.enable = true;
}
