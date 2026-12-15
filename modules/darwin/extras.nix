{ inputs, ... }:
{
  imports = [
    # keep-sorted start
    inputs.home-manager.darwinModules.home-manager
    inputs.modules.darwinModules.default
    # keep-sorted end
  ];
}
