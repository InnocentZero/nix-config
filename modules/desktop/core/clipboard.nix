#| # Wayland clipboard
#|
#| I keep clipboard history in Cliphist and use `wl-clipboard` for copying and
#| pasting from scripts. The history watcher starts with the graphical session rather
#| than every login.
#|
{
  pkgs,
  lib,
  config,
  ...
}:

{
  # Add cliphist and wl-clipboard
  environment.systemPackages = with pkgs; [
    wl-clipboard
  ];

  userconfig.services.cliphist = {
    enable = true;
    systemdTargets = [ "graphical-session.target" ];
    # increase the limit of the storage
    extraOptions = [
      "-max-dedupe-search"
      "10"
      "-max-items"
      "5000"
    ];
  };
}
