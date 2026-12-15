{ inputs, ... }:
{
  imports = [
    # keep-sorted start
    inputs.lazyvim.homeManagerModules.default
    inputs.modules.homeManagerModules.default
    # keep-sorted end
  ];
}
