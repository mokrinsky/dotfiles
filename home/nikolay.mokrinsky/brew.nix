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

    # Applications to install from Mac App Store using mas.
    # You need to install all these Apps manually first so that your apple account have records for them.
    # otherwise Apple Store will refuse to install them.
    # For details, see https://github.com/mas-cli/mas
    masApps = {
      Pages = 409201541;
      Keynote = 409183694;
      "The Unarchiver" = 425424353;
      Numbers = 409203825;
    };

    # `brew install`
    brews = [
      "hashicorp/tap/terraform"
      "saml2aws"
    ];

    # `brew install --cask`
    casks = [
      "arc"
      "pgadmin4"
      "tinycast"
      "spotify"
      "sublime-text"
      "telegram-desktop"
      "wireshark-app"
    ];
  };
}
