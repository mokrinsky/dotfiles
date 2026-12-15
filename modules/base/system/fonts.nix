{
  lib,
  pkgs,
  ...
}:
{
  fonts.packages = lib.attrValues {
    inherit (pkgs.nerd-fonts) symbols-only jetbrains-mono;
  };
}
