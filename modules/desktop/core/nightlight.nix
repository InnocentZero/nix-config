#| # Scheduled night light
#|
#| I use a fixed dawn and dusk schedule to warm the display without location
#| detection.
#|
{ pkgs, config, ... }:

{
  userconfig.services.gammastep = {
    enable = true;
    settings.general.adjustment-method = "wayland";
    tray = false;
    dawnTime = "5:00-6:15";
    duskTime = "18:35-20:15";
    temperature = {
      day = 6500;
      night = 3500;
    };
  };
}
