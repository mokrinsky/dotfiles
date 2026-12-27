{ lib, config, ... }:
{
  time = {
    timeZone = lib.mkDefault (if config.garden.profiles.server.enable then "UTC" else "Europe/Sofia");
    hardwareClockInLocalTime = true;
  };

  i18n = {
    defaultLocale = lib.mkDefault "en_US.UTF-8";
  };
}
