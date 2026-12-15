{ inputs, ... }:
{
  imports = [
    # keep-sorted start
    inputs.disko.nixosModules.default
    inputs.home-manager.nixosModules.home-manager
    inputs.modules.nixosModules.default
    # keep-sorted end
  ];
}
