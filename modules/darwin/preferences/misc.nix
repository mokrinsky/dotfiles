{
  system.defaults = {
    # stop asking me if I'm sure I want to open an app downloaded from the internet
    # I know i downloaded it, I'm sure
    LaunchServices.LSQuarantine = false;

    NSGlobalDomain = {
      # disable auto capitalization
      NSAutomaticCapitalizationEnabled = false;

      # disable auto dash substitution
      NSAutomaticDashSubstitutionEnabled = false;

      # disable auto period substitution
      NSAutomaticPeriodSubstitutionEnabled = false;

      # disable auto quote substitution
      NSAutomaticQuoteSubstitutionEnabled = false;

      # disable auto spelling correction
      NSAutomaticSpellingCorrectionEnabled = false;

      # expand save panel by default
      NSNavPanelExpandedStateForSaveMode = true;
      NSNavPanelExpandedStateForSaveMode2 = true;
    };

    CustomUserPreferences = {
      # Add a context menu item for showing the Web Inspector in web views
      NSGlobalDomain = {
        WebKitDeveloperExtras = true;
        AppleActionOnDoubleClick = "Maximize";
        AppleMiniaturizeOnDoubleClick = 0;
        ApplePressAndHoldEnabled = false;
        AppleReduceDesktopTinting = 0;
      };
      "com.apple.TimeMachine" = {
        DoNotOfferNewDisksForBackup = false;
      };
      "com.apple.desktopservices" = {
        # Avoid creating .DS_Store files on network or USB volumes
        DSDontWriteNetworkStores = true;
        DSDontWriteUSBStores = true;
      };
    };
  };
}
