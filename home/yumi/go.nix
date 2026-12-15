{ config, ... }:
{
  programs.go = {
    inherit (config.garden.profiles.workstation) enable;
  };
}
