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
    users.users.yumi.openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEsg/AVpbazGX7Md5gctnTe0zNNVIl8ctnmOkXcdGXjs"
    ];
  };
}
