{ lib, ... }:
let
  inherit (lib.modules) mkForce;
in
{
  # allow ssh into the system for headless installs
  systemd.services.sshd.wantedBy = mkForce [ "multi-user.target" ];
  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEsg/AVpbazGX7Md5gctnTe0zNNVIl8ctnmOkXcdGXjs cardno:20_871_074"
  ];
}
