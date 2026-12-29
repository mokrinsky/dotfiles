{ inputs, ... }:
{
  garden.services.consul = {
    retryJoin = with inputs.dictionary; [
      araragi.tailscale
      hanekawa.tailscale
    ];
    retryJoinWan = with inputs.dictionary; [
      homelab_external.ens3
      araragi.ens3
      hanekawa.ens3
    ];
  };

  home-manager.users.yumi = {
    garden.programs.defaults.shell = "bash";
  };
}
