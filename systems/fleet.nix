# the type of a host's entry in fleet.toml. anything that isn't one of the
# options below is the host's garden config
{
  lib,
  name,
  config,
  options,
  ...
}:
let
  inherit (lib.lists) optional;
  inherit (lib.options) mkOption;
  inherit (lib.types)
    anything
    attrsOf
    deferredModule
    enum
    listOf
    str
    ;

  files = builtins.filter builtins.pathExists (
    map (file: ./${config.source}/${file}) [
      "default.nix"
      "hardware.nix"
      "secrets.nix"
      "users.nix"
    ]
  );

  garden = removeAttrs config (builtins.attrNames options);
in
{
  freeformType = attrsOf anything;

  options = {
    arch = mkOption {
      type = str;
      default = "x86_64";
      description = "The host's cpu architecture, which the flake builds it for";
    };

    class = mkOption {
      type = enum [
        "nixos"
        "darwin"
        "iso"
      ];
      default = "nixos";
      description = "What the flake builds the host as";
    };

    description = mkOption {
      type = str;
      default = "";
      description = "One line about the host";
    };

    hostname = mkOption {
      type = str;
      default = name;
      description = "The host's networking.hostName, when it differs from its name in the fleet";
    };

    source = mkOption {
      type = str;
      default = name;
      example = "ru";
      description = "The directory under systems/ the host's nix comes from, for hosts that share one";
    };

    modules = mkOption {
      type = listOf deferredModule;
      readOnly = true;
      internal = true;
      default =
        files
        ++ optional (garden != { }) {
          _file = ./fleet.toml;
          inherit garden;
        };
      description = "What the host is built from beyond its class: its garden config and the nix in systems/<source>";
    };
  };
}
