/**
  mkHost builds a host from its entry in systems/fleet.toml. it hands the host
  `inputs'`, `self'` and the flake's own `pkgs`, and picks nixosSystem or
  darwinSystem by the host's class

  # Type

  ```
  mkHost :: String -> { arch :: String, class :: String, hostname :: String, modules :: [Module], ... } -> AttrSet
  ```

  the second argument is the host's entry in systems/fleet.toml, typed by
  systems/fleet.nix, whose modules carry the host's garden config and its
  systems/<host>/*.nix

  # Example

  ```nix
    mkHost "myhost" {
      arch = "x86_64";
      class = "nixos";
      hostname = "myhost";
      modules = [ { garden.profiles.server.enable = true; } ];
    }
  ```
*/
{
  lib,
  inputs,
  pkgsFor,
}:
name:
{
  arch,
  class,
  hostname,
  modules,
  ...
}:
let
  inherit (inputs) self darwin nixpkgs;

  os =
    {
      iso = "linux";
      nixos = "linux";
    }
    .${class} or class;
  system = "${arch}-${os}";

  evalHost = if class == "darwin" then darwin.lib.darwinSystem else nixpkgs.lib.nixosSystem;

  # without flake-parts we recreate `inputs'` ourselves, see
  # <https://isabelroses.com/blog/custom-lib-nixossystem/#the-final-touch>
  inputs' = lib.attrsets.mapAttrs (_: lib.attrsets.mapAttrs (_: v: v.${system} or v)) inputs;
in
evalHost {
  # `specialArgs` should only be used for arguments that need to be evaluated
  # when resolving module structure (like in imports). for everything else we
  # have `_module.args`
  specialArgs = {
    inherit inputs self;
  };

  modules =
    modules
    ++ [
      # import the files required for the class
      "${self}/modules/${class}/default.nix"

      # recall `specialArgs` would take be preferred when resolving module structure
      # well this is how we do it use it for all args that don't need to rosolve module structure
      {
        key = "dotfiles#specialArgs";
        _file = "${__curPos.file}";

        _module.args = {
          inherit inputs';
          self' = inputs'.self;
          # the host's key in systems/fleet.toml, `hostname` may differ from it
          fleetName = name;
        };
      }

      {
        key = "dotfiles#hostname";
        _file = "${__curPos.file}";

        networking.hostName = hostname;
      }

      {
        key = "dotfiles#nixpkgs";
        _file = "${__curPos.file}";

        # every host takes the nixpkgs the flake already instantiated for its
        # system (modules/flake/default.nix), rather than creating its own
        nixpkgs.pkgs = pkgsFor.${system};
      }
    ]
    # nixos needs to be told that nothing else may configure nixpkgs, nix-darwin
    # has no such module and only asserts that `nixpkgs.config` was left alone
    ++ lib.lists.optional (class != "darwin") nixpkgs.nixosModules.readOnlyPkgs
    # without supplying an upstream nixpkgs source, nix-darwin will not be able to build
    # and will complain and log an error demanding that you must set this value
    ++ lib.lists.optional (class == "darwin") {
      key = "dotfiles#nixpkgs-darwin";
      _file = "${__curPos.file}";

      nixpkgs.source = nixpkgs;
    };
}
