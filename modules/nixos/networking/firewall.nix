{
  self,
  lib,
  config,
  ...
}:
let
  inherit (lib) mkForce;
  inherit (self.lib) portProtocolOptions;
in
{
  options.garden.services.firewalld = {
    extraServices = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Extra services to add to the firewalld configuration.";
    };
    extraPorts = lib.mkOption {
      type = lib.types.listOf (lib.types.submodule portProtocolOptions);
      description = "Extra ports to add to the firewalld configuration.";
      default = [ ];
      example = [
        {
          port = 8080;
          protocol = "tcp";
        }
      ];
    };
  };

  config = {
    # TODO: IFD, we can remove that by getting the default config from
    # https://github.com/evilsocket/opensnitch/blob/master/daemon/default-config.json
    #
    # enable opensnitch firewall
    # inactive until opensnitch UI is opened
    # services.opensnitch.enable = device.type != "server";

    networking = {
      nftables.enable = true;

      firewall = {
        enable = true;

        allowedTCPPorts = [ ];
        allowedUDPPorts = [ ];

        allowedTCPPortRanges = [ ];
        allowedUDPPortRanges = [ ];

        # allow servers to be pinnged, but not our clients
        allowPing = config.garden.profiles.server.enable;

        # make a much smaller and easier to read log
        logReversePathDrops = true;
        logRefusedConnections = true;

        # Don't filter DHCP packets, according to nixops-libvirtd
        checkReversePath = mkForce false;
      };
    };

    services.firewalld = {
      enable = true;
      zones.local = {
        services = config.garden.services.firewalld.extraServices;
        ports = config.garden.services.firewalld.extraPorts;
        protocols = [
          "icmp"
          "ipv6-icmp"
        ];
        target = "DROP";
        masquerade = true;
        forward = true;
      };
    };
  };
}
