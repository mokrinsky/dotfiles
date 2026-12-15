{
  pkgs,
  config,
  ...
}:
{
  programs.java = {
    inherit (config.garden.profiles.workstation) enable;
    package = pkgs.openjdk;
    installMaven = true;
  };
}
