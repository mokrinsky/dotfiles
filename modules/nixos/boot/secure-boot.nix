{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib.modules) mkIf;
  inherit (lib.options) mkEnableOption;
  sys = config.garden.system.boot;
in
{
  # https://wiki.nixos.org/wiki/Secure_Boot
  options.garden.system.boot.secureBoot = mkEnableOption "secure-boot and load necessary packages";

  config = mkIf sys.secureBoot {
    garden.packages = { inherit (pkgs) sbctl; };

    boot = {
      bootspec.enable = true;
    };
  };
}
