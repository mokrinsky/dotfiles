{ config, self, ... }:
let
  inherit (self.lib) mkSecret;
  hostname = config.system.name;
in
{
  sops.secrets = {
    ccd-nl2 = mkSecret {
      inherit hostname;
      key = "ccd/nl2";
      file = "openvpn";
      path = "/etc/openvpn/ccd/nl2";
      mode = "0444";
    };
    ccd-bogoden = mkSecret {
      inherit hostname;
      key = "ccd/bogoden";
      file = "openvpn";
      path = "/etc/openvpn/ccd/bogoden";
      mode = "0444";
    };
    ccd-mikrotik = mkSecret {
      inherit hostname;
      key = "ccd/mikrotik";
      file = "openvpn";
      path = "/etc/openvpn/ccd/mikrotik";
      mode = "0444";
    };
    ccd-cup = mkSecret {
      inherit hostname;
      key = "ccd/cup";
      file = "openvpn";
      path = "/etc/openvpn/ccd/cup";
      mode = "0444";
    };
    ccd-bacup = mkSecret {
      inherit hostname;
      key = "ccd/bacup";
      file = "openvpn";
      path = "/etc/openvpn/ccd/bacup";
      mode = "0444";
    };

  };
}
