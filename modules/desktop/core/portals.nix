#| # Desktop portals
#|
#| GNOME and GTK portal backends
#| GNOME takes priority, GTK is the fallback. If a
#| picker or screen capture breaks, check the selected backend, app ID, and
#| compositor rule before widening sandbox access.
#|
{ pkgs, ... }:

{
  #| enable the portal services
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
