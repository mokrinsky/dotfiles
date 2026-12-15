{
  lib,
  self,
  self',
  config,
  inputs,
  inputs',
  pkgs,
  ...
}:
let
  inherit (lib) genAttrs;
in
{
  home-manager = {
    verbose = true;
    useUserPackages = true;
    useGlobalPkgs = false;
    backupFileExtension = "bak";

    users = genAttrs config.garden.system.users (name: {
      imports = [ ./${name} ];
    });

    extraSpecialArgs = {
      inherit
        inputs
        inputs'
        self
        self'
        pkgs
        ;
    };

    # we should define grauntied common modules here
    sharedModules = [ (self + /modules/home/default.nix) ];
  };
}
