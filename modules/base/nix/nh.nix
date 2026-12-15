{
  config,
  pkgs,
  lib,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
in
{
  programs.nh = {
    enable = true;

    clean = {
      enable = !config.nix.gc.automatic;
    }
    // lib.optionalAttrs isDarwin {
      interval = [ { Weekday = 0; } ];
    };
  };
}
