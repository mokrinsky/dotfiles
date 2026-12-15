{
  self,
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib) map mkIf mkMerge;
  inherit (lib.hm.dag) entryBefore;
  inherit (self.lib.helpers) giturl;
in
{
  programs.mergiraf = {
    inherit (config.garden.profiles.workstation) enable;
  };

  programs.git = {
    inherit (config.garden.profiles.workstation) enable;
    package = pkgs.gitMinimal;
    settings = {
      user.name = "Nikolay Mokrinsky";
      user.email = "nikolay.mokrinsky" + "@" + "ringcentral" + "." + "com"; # obsfuscate email to prevent webscrapper spam
    };

    lfs = {
      enable = true;
      skipSmudge = true; # we don't want another ctp/userstyles situation
    };

    # git commit signing
    signing = {
      key = "EA54E892D96C779E1FA64E0A73CC011921471A15"; # gitleaks:allow
      signByDefault = true;
    };

    hooks = {
      pre-commit = pkgs.writeShellScript "pre-commit" ''
        ARGS=(hook-impl --config=.pre-commit-config.yaml --hook-type=pre-commit --skip-on-missing-config)
        HERE="$(cd "$(dirname "$0")" && pwd)"
        ARGS+=(--hook-dir "$HERE" -- "$@")

        exec ${pkgs.prek}/bin/prek "''${ARGS[@]}"
      '';
    };

    settings = {
      init.defaultBranch = "master";
      repack.usedeltabaseoffset = "true";
      color = {
        ui = "yes";
        pager = "yes";
      };
      diff.algorithm = "histogram"; # a much better diff
      help.autocorrect = 10; # 1 second warning to a typo'd command

      core = {
        whitespace = "fix,-indent-with-non-tab,trailing-space,cr-at-eol";
        editor = "nvim";
      };

      # nice quality of life improvements
      branch = {
        autosetupmerge = "true";

        # sorts branches so the newst ones by latest commit are at the top
        sort = "committerdate";
      };

      commit.verbose = true;

      # prune branches that are no longer on the remote
      fetch.prune = true;

      # equivalent to --ff-only
      pull.ff = "only";

      push = {
        # the default functionality is to push the current branch that i am on to the remote
        default = "current";

        # if a remote does not have a branch that i have, create it
        autoSetupRemote = true;
      };

      # nicer diffing for merges
      merge = {
        stat = "true";
        conflictstyle = "diff3";
        tool = "meld";
      };

      rebase = {
        # https://andrewlock.net/working-with-stacked-branches-in-git-is-easier-with-update-refs/
        updateRefs = true;

        autoSquash = true;
        autoStash = true;
      };

      rerere = {
        enabled = true;
        autoupdate = true;
      };

      status = {
        short = true;
        branch = true;
      };

      diff.mnemonicprefix = true;

      # prevent data corruption
      transfer.fsckObjects = true;
      fetch.fsckObjects = true;
      receive.fsckObjects = true;

      url = mkMerge (
        map giturl [
          {
            domain = "github.com";
            alias = "github";
          }
          {
            domain = "gitlab.com";
            alias = "gitlab";
          }
        ]
      );

      alias = {
        df = "!git hist | peco | awk '{print $2}' | xargs -I {} git diff {}^ {}";
        fuck = "commit --amend -m";
        unstage = "restore --staged --";
        graph = "log --all --decorate --graph";
        af = "!git add $(git ls-files -m -o --exclude-standard | fzf -m)";
        hist = ''!git log --pretty=format:"%Cgreen%h %Creset%cd %Cblue[%cn] %Creset%s%C(yellow)%d%C(reset)" --graph --date=relative --decorate --all'';
        llog = ''!git log --graph --name-status --pretty=format:"%C(red)%h %C(reset)(%cd) %C(green)%an %Creset%s %C(yellow)%d%Creset" --date=relative'';
        cb = "!f() { git checkout master || git checkout main; git pull; git checkout -b $1; }; f";
        difft = "-c diff.external=\"${lib.getExe pkgs.difftastic} --color auto --background light --display side-by-side\" diff";
      };
    };
    ignores = [
      # system residue
      ".cache/"
      ".DS_Store"
      ".Trashes"
      ".Trash-*"
      "*.bak"
      "*.swp"
      "*.swo"
      "*.elc"
      ".~lock*"

      # build residue
      "tmp/"
      "target/"
      "result"
      "result-*"
      "*.exe"
      "*.exe~"
      "*.dll"
      "*.so"
      "*.dylib"

      # ide residue
      ".idea/"
      ".vscode/"

      # dependencies
      ".direnv/"
      "node_modules"
      "vendor"

      ".envrc"
      ".gong.yaml"
    ];
  };
  home.activation = mkIf (pkgs.stdenv.hostPlatform.isDarwin && config.programs.git.enable) {
    removeExistingGitconfig = entryBefore [ "checkLinkTargets" ] ''
      rm -f ~/.gitconfig
    '';
  };

}
