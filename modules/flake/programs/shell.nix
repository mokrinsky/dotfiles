# the dev shell, with the git hooks installed on entry
{
  pkgs,
  treefmt,
  git-hooks,
}:
pkgs.mkShellNoCC {
  shellHook = ''
    ${git-hooks.shellHook}
    echo 1>&2 "Welcome to the development shell!"
    just help
  '';
  name = "dotfiles";

  packages = [
    treefmt.config.build.wrapper
    pkgs.lixPackageSets.lix_2_96.lix
    pkgs.nh
    pkgs.gitMinimal
    pkgs.just
    pkgs.sops
  ]
  ++ git-hooks.enabledPackages;

  env = {
    DIRENV_LOG_FORMAT = "";
    FLAKE = ".";
    NH_FLAKE = ".";
  };

  meta.description = "Development shell for this configuration";
}
