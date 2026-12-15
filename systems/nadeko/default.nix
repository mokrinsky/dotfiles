{ inputs, ... }:
{
  garden.services.consul = {
    retryJoin = with inputs.dictionary; [
      cup.tailscale
      hanekawa.tailscale
    ];
    retryJoinWan = with inputs.dictionary; [
      homelab_external.ens3
      cup.ens3
      hanekawa.ens3
    ];
  };

  home-manager.users.yumi = {
    garden.programs.defaults.shell = "bash";
  };
}
