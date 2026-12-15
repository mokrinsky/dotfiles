{
  system.defaults = {
    # enable natural scrolling
    ".GlobalPreferences"."com.apple.mouse.scaling" = 1.0;

    NSGlobalDomain = {
      "com.apple.springing.delay" = 0.5;
      "com.apple.springing.enabled" = true;
      "com.apple.swipescrolldirection" = true;
      "com.apple.trackpad.forceClick" = true;
    };

    trackpad = {
      # enable tap to click
      Clicking = true;

      # enable two finger right click
      TrackpadRightClick = true;

      # enable three finger drag, disabled so I can swap workspaces with 3 fingers
      TrackpadThreeFingerDrag = false;
    };
  };
}
