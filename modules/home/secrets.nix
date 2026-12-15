{
  lib,
  self,
  name,
  config,
  inputs,
  osConfig,
  pkgs,
  ...
}:
let
  inherit (lib) optionalAttrs mergeAttrsList;
in
{
  imports = [ inputs.sops.homeManagerModules.sops ];

  config = {
    sops = {
      package = lib.mkIf (osConfig ? sops) osConfig.sops.package;
      defaultSopsFile = "${self}/secrets/users/${name}.yaml";
      gnupg.home = config.programs.gpg.homedir;
    };
    garden.packages = mergeAttrsList [
      {
        inherit (pkgs)
          sops
          ;
      }

      (optionalAttrs config.garden.profiles.workstation.enable {
        inherit (pkgs)
          yubikey-manager
          ;
      })
    ];
  };
}
