{
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./aerospace.nix
    ./atuin.nix
    ./bash.nix
    ./brew.nix
    ./direnv.nix
    ./docs.nix
    ./fish.nix
    ./fonts.nix
    ./ghostty.nix
    ./git.nix
    ./global.nix
    ./go.nix
    ./gpg.nix
    ./java.nix
    ./k8s.nix
    ./neovim.nix
    ./python.nix
    ./shellAlias.nix
    ./sketchybar.nix
    ./ssh.nix
    ./starship.nix
    ./syncthing.nix
    ./tmux.nix
    ./wireguard.nix
  ];

  config.home = {
    language.base = "en_US.UTF-8";
    enableNixpkgsReleaseCheck = true;
    activation = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      activateDarwinUserDefaults = lib.hm.dag.entryAfter [ "setDarwinDefaults" ] ''
        /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
      '';
    };
  };
}
