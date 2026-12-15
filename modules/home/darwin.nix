{ lib, pkgs, ... }:
let
  inherit (lib) mkIf;
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
in
{
  config = mkIf isDarwin {
    targets.darwin.defaults = {
      NSGlobalDomain = {
        AppleLocale = "it"; # dd/mm/yyyy - 3.14 - 10,000 - week starts on Monday
        AppleLanguages = [
          "it"
          "en"
          "ru-RU"
        ];
      };
    };
  };
}
