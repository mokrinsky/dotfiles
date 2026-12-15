{
  system.defaults = {
    dock = {
      autohide = true;

      # autohide delay
      autohide-delay = 0.0;

      # autohide animation duration
      autohide-time-modifier = 0.5;

      # dock position
      orientation = "right";

      # dock icon size
      tilesize = 45;

      largesize = null;
      magnification = false;
      mineffect = "genie";

      # show running apps
      static-only = false;

      # disable recent apps
      show-recents = false;

      # show hidden apps
      showhidden = false;

      # disable recent spaces
      mru-spaces = false;

      # workaround so aerospace won't display small previews
      expose-group-apps = true;

      # customize Hot Corners
      #  1: Disabled
      #  2: Mission Control
      #  3: Application Windows
      #  4: Desktop
      #  5: Start Screen Saver
      #  6: Disable Screen Saver
      #  7: Dashboard
      #  10: Put Display to Sleep
      #  11: Launchpad
      #  12: Notification Center
      #  13: Lock Screen
      #  14: Quick Note
      wvous-tl-corner = 1;
      wvous-tr-corner = 1;
      wvous-bl-corner = 1;
      wvous-br-corner = 1;
    };
  };
}
