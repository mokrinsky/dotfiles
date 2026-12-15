{
  pkgs,
  self,
  treefmt,
  git-hooks,
}:
{
  lib = import ./lib.nix { inherit pkgs self; };
  port-collector = import ./port-collector.nix { inherit pkgs self; };
  pre-commit = git-hooks;
  treefmt = treefmt.config.build.check self;
}
