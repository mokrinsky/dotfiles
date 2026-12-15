{ lib, inputs, ... }:
let
  inherit (lib)
    attrNames
    filterAttrs
    isType
    mapAttrs
    mkForce
    ;

  flakeInputs = filterAttrs (name: value: isType "flake" value && name != "self") inputs;
in
{
  nix = {
    # pin the inputs to avoid downloading and evaluating new versions every time
    # mkForce: nixpkgs sets its own registry entry, see https://github.com/NixOS/nixpkgs/pull/388090
    registry = mapAttrs (_: flake: mkForce { inherit flake; }) flakeInputs;

    # point at the registry names, not at store paths: the registry is read on every call,
    # so shells that are already open see the new versions right after a rebuild
    nixPath = map (name: "${name}=flake:${name}") (attrNames flakeInputs);
  };
}
