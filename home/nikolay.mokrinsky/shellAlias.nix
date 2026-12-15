{ config, lib, ... }:
let
  aliases = {
    mkdir = "mkdir -pv"; # always create pearent directory
    ls = "eza";
    cat = "bat --decorations never --paging never";
    dig = "doggo";
    vimdiff = "nvim -d";
    vi = "nvim";
    vim = "nvim";
  };
in
lib.mkIf config.garden.profiles.workstation.enable {
  # This configuration creates the shell aliases across: bash, zsh and fish
  programs = {
    fish.shellAliases = aliases;
    bash.shellAliases = aliases;
    zsh.shellAliases = aliases;
  };
}
