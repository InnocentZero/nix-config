#| # Desktop portals
#|
#| I use GNOME and GTK portal backends so sandboxed apps can ask for files, screen
#| sharing, and desktop settings. GNOME takes priority, GTK is the fallback. If a
#| picker or screen capture breaks, I check the selected backend, app ID, and
#| compositor rule before widening sandbox access.
#|
{ pkgs, ... }:

{
  # enable the portal services
  xdg.portal = {
    enable = true;

    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome
    ];

    config.common.default = [
      "gnome"
      "gtk"
    ];
  };
}
