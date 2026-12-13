#| # Desktop notifications
#|
#| I use Mako for desktop notifications. The idle daemon’s warning gets its own
#| prominent style so it doesn’t blend in with ordinary messages. I prefer Mako
#| over the usual ashell notifs so that blocking mako doesn't block everything
#|
{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    #| Need it for scripts and such
    libnotify
  ];

  userconfig.services.mako = {
    enable = true;

    settings = {
      max-history = 4;
      sort = "-time";
      icons = true;

      background-color = "#1d1d20";
      text-color = "#deddda";
      border-color = "#deddda";

      progress-color = "over #4f4f4f";

      "urgency=high" = {
        border-color = "#ed333b";
      };

      "app-name=screenlockwarning" = {
        anchor = "center";
        font = "monospace 16";
        default-timeout = 3000;
      };

      "app-name=\"NetworkManager Applet\"" = {
        default-timeout = 5000;
      };
    };
  };
}
