{
  pkgs,
  config,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;
in
{
  config = {
    homebrew.casks = [ "ghostty" ];

    programs.ghostty = {
      package = if isLinux then pkgs.ghostty else pkgs.writeScriptBin "__dummy-ghostty" "";
      inherit (config.garden.profiles.workstation) enable;
      installBatSyntax = if isLinux then true else false;
      settings = {
        font-family = "JetBrainsMono NFM Regular";
        macos-titlebar-style = "hidden";
        background-opacity = 0.9;
        background-blur = "macos-glass-regular";
        window-padding-x = 15;
        window-padding-y = "5,15";
        copy-on-select = "clipboard";
        link-url = true;
      };
    };
  };
}
