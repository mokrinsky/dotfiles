{
  ids.gids.nixbld = 30000;

  home-manager.users."nikolay.mokrinsky" = {
    programs = {
      zsh.enable = true;
      bash.enable = true;
    };
    services = {
      aerospace.enable = true;
      sketchybar.enable = true;
    };
  };
}
