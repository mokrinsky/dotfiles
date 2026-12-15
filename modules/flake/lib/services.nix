{ lib }:
let
  inherit (lib.types)
    str
    enum
    either
    port
    submodule
    nullOr
    ;
  inherit (lib.options) mkOption mkEnableOption;
  inherit (lib.attrsets) recursiveUpdate;

  mkGraphicalService = recursiveUpdate {
    Unit.PartOf = [ "graphical-session.target" ];
    Unit.After = [ "graphical-session.target" ];
    Install.WantedBy = [ "graphical-session.target" ];
  };

  /**
    A quick way to use my services abstraction

    # Arguments

    - [name]: The name of the service

    # Type

    ```
    mkServiceOption :: String -> (Int -> String -> String -> AttrSet) -> AttrSet
    ```
  */
  mkServiceOption =
    name:
    {
      port ? 0,
      host ? "127.0.0.1",
      domain ? "",
    }:
    {
      enable = mkEnableOption "Enable the ${name} service";

      host = mkOption {
        type = str;
        default = host;
        description = "The host for ${name} service";
      };

      port = mkOption {
        type = lib.types.port;
        default = port;
        description = "The port for ${name} service";
      };

      domain = mkOption {
        type = str;
        default = domain;
        defaultText = "networking.domain";
        description = "Domain name for the ${name} service";
      };
    };

  /**
    Options for putting a service behind nginx on its own domain. the module
    decides what the vhost looks like (cloudflare, acme, locations)

    # Arguments

    - [name]: The name of the service
    - [domain]: The default domain

    # Type

    ```
    mkNginxProxyOption :: String -> String -> AttrSet
    ```
  */
  mkNginxProxyOption = name: domain: {
    enable = mkEnableOption "the nginx vhost for ${name}";

    domain = mkOption {
      type = str;
      default = domain;
      description = "Domain name nginx serves ${name} on";
    };
  };

  mkPortOption =
    {
      optional ? false,
    }:
    mkOption {
      type =
        let
          type = either port (submodule {
            options = {
              from = mkOption { type = port; };
              to = mkOption { type = port; };
            };
          });
        in
        if optional then (nullOr type) else type;
      description = "";
      apply =
        value: if builtins.isAttrs value then "${toString value.from}-${toString value.to}" else value;
    };

  protocolOption = mkOption {
    type = enum [
      "tcp"
      "udp"
      "sctp"
      "dccp"
    ];
    description = "The protocol for the service";
  };

  portProtocolOptions = {
    options = {
      port = mkPortOption { };
      protocol = protocolOption;
    };
  };
in
{
  inherit
    mkGraphicalService
    mkServiceOption
    mkNginxProxyOption
    portProtocolOptions
    protocolOption
    mkPortOption
    ;
}
