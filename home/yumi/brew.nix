{
  pkgs,
  osConfig,
  config,
  lib,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  inherit (config.garden.profiles.workstation) enable;
in
{
  homebrew = {
    enable = isDarwin && enable;

    caskArgs.require_sha = true;
    global = {
      autoUpdate = false;
      brewfile = true;
    };

    enableBashIntegration = config.programs.bash.enable;
    enableFishIntegration = config.programs.fish.enable;
    enableZshIntegration = config.programs.zsh.enable;

    onActivation = {
      # autoUpdate = true; # this should be managed by nix-homebrew
      upgrade = true;
      # 'zap': uninstalls all formulae (and related files) not listed here.
      cleanup = "zap";
    };

    # if we don't do this nix-darwin may attempt to remove our taps
    # even when they are managed by nix-homebrew
    taps = lib.map (name: {
      inherit name;
      trusted = true;
    }) (builtins.attrNames osConfig.nix-homebrew.taps);

    # `brew install`
    brews = [
      "hashicorp/tap/consul"
      "hashicorp/tap/nomad"
      "hashicorp/tap/terraform"
      "hashicorp/tap/vault"
      "hashicorp/tap/packer"
    ];

    # `brew install --cask`
    casks = [
      "arc"
      "cyberduck"
      "discord"
      "iina"
      "notion"
      "obsidian"
      "prismlauncher"
      "spotify"
      "sublime-text"
      "telegram-desktop"
      "tinycast"
      "wireshark-app"
    ];
  };
}
