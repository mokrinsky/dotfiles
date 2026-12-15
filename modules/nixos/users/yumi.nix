{
  lib,
  config,
  ...
}:
let
  inherit (lib) elem mkIf;
in
{
  config = mkIf (elem "yumi" config.garden.system.users) {
    users.users.yumi = {
      hashedPassword = "$y$j9T$qd1jkR0.M2iMSRanpr4iq.$qAinGlTMPMlb0wLzOLi8S6XY35G.k2HJSfPXWfIwWl9";
    };
  };
}
