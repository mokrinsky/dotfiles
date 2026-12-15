{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib)
    mkIf
    mkDefault
    mkOption
    mkEnableOption
    ;
  inherit (lib.types) bool listOf str;

  inherit (config.services) tailscale;

  cfg = config.garden.system.networking.tailscale;
in
{
  options.garden.system.networking.tailscale = {
    enable = mkEnableOption "Tailscale VPN" // {
      default = false;
      defaultText = "false";
    };

    defaultFlags = mkOption {
      type = listOf str;
      default = [ "--ssh" ];
      description = ''
        A list of command-line flags that will be passed to the Tailscale daemon on startup
        using the {option}`config.services.tailscale.extraUpFlags`.
        If `isServer` is set to true, the server-specific values will be appended to the list
        defined in this option.
      '';
    };

    isClient = mkOption {
      type = bool;
      default = config.garden.profiles.workstation.enable;
      defaultText = lib.literalExpression "config.garden.profiles.workstation.enable";
      example = true;
      description = ''
        Whether the target host should utilize Tailscale client features";
        This option is mutually exclusive with {option}`config.services.tailscale.isServer` as they both
        configure Taiscale, but with different flags
      '';
    };

    isServer = mkOption {
      type = bool;
      default = config.garden.profiles.server.enable;
      defaultText = lib.literalExpression "config.garden.profiles.server.enable";
      example = true;
      description = ''
        Whether the target host should utilize Tailscale server features.
        This option is mutually exclusive with {option}`config.services.tailscale.isClient` as they both
        configure Taiscale, but with different flags
      '';
    };
  };

  config = mkIf cfg.enable {
    # make the tailscale command usable to users
    garden.packages = { inherit (pkgs) tailscale; };

    services.firewalld = {
      zones.local.interfaces = [ tailscale.interfaceName ];
      services.tailscale = {
        version = pkgs.tailscale.meta.name;
        description = pkgs.tailscale.meta.description;
        ports = [
          {
            inherit (tailscale) port;
            protocol = "udp";
          }
        ];
      };
    };

    networking.firewall = {
      checkReversePath = "loose";
    };

    # enable tailscale, inter-machine VPN service
    services.tailscale = {
      enable = true;
      permitCertUid = "root";
      useRoutingFeatures = mkDefault "server";
      extraUpFlags = cfg.defaultFlags ++ [ "--advertise-exit-node" ];
      extraSetFlags = [ "--accept-routes" ];
    };

    # to avoid extra race condition, lets just add oneshot that checks if tailscale received ip and bind ask other services to wait this one
    systemd.services.tailscale-online = {
      description = "Wait for tailscale0 IPv4";
      after = [ "tailscaled.service" ];
      bindsTo = [ "tailscaled.service" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        TimeoutStartSec = "5min";
      };
      script = ''
        until [ -n "$(${pkgs.iproute2}/bin/ip -4 -o addr show dev tailscale0 2>/dev/null)" ]; do
          sleep 1
        done
      '';
    };

    # server can't be client and client be server
    assertions = [
      (mkIf (cfg.isClient == cfg.isServer) {
        assertion = false;
        message = ''
          You have enabled both client and server features of the Tailscale service. Unless you are providing your own UpFlags, this is probably not what you want.
        '';
      })
    ];
  };
}
