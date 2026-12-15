{ pkgs, config, ... }:
{
  programs.ssh = {
    inherit (config.garden.profiles.workstation) enable;
    package = pkgs.openssh;
    enableDefaultConfig = false;
    includes = [
      "config_personal"
    ];

    settings = {
      "*" = {
        hashKnownHosts = true;
        compression = true;
        serverAliveInterval = 15;
        forwardAgent = true;
      };
    };
  };
}
