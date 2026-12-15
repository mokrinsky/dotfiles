{ inputs, ... }:
{
  garden.networking.networkmanager.profiles.ens3.ipv4.address01 = "${inputs.dictionary.ougi.ens3}/24";

  home-manager.users.yumi = {
    garden.programs.defaults.shell = "bash";
  };
}
