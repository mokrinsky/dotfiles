# the git hooks, run in the dev shell and as `checks.<system>.pre-commit`
{
  inputs,
  system,
  treefmt,
}:
let
  inherit (inputs.nixpkgs) lib;

  # don't format these
  excludes = [
    "flake.lock"
    "r'.+.age$'"
    "r'.+.patch$'"
  ];

  mkHook =
    prev:
    lib.attrsets.recursiveUpdate {
      inherit excludes;
      enable = true;
      fail_fast = true;
      verbose = true;
    } prev;
in
# git-hooks evaluates the hooks on its own nixpkgs: its tool list reaches
# packages through aliases (e.g. elixir), which the flake's pkgs turns off
inputs.git-hooks.lib.${system}.run {
  src = inputs.self;
  inherit excludes;

  hooks = {
    actionlint = mkHook { };
    gitleaks = mkHook { };
    # make sure our nix code is of good quality before we commit
    statix = mkHook { };
    deadnix = mkHook { };

    # i like conventional commits but i'm too stupid to remember them
    convco = mkHook { };

    # ensure we have nice formatting. treefmt runs every formatter from
    # formatter.nix, so they don't get hooks of their own
    treefmt = mkHook {
      package = treefmt;
    };
    editorconfig-checker = mkHook {
      enable = lib.modules.mkForce false;
      always_run = true;
    };

    # make sure there are no typos in the code
    typos = mkHook {
      excludes = [
        "secrets/.*"
        "static/.*"
        ".*/syncthing.nix"
        ".*/git-hooks.nix"
        "systems/fleet.toml"
      ];
      settings = {
        write = true;
        ignored-words = [
          "nix"
          "flake"
          "flake.nix"
          "flake.lock"
          "nixpkgs"
          "nixpkgs-fmt"
          "hda"
          "noice"
          "bacup"
          "flate"
        ];
      };
    };
  };
}
