{
  home-manager.users.yumi = {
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
