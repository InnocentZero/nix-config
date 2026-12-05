#| # Xwayland for legacy apps
#|
#| I install the rootless Xwayland helper separately so X11 apps can use a Wayland
#| compositor without running a full desktop just for compatibility.
#|
{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.xwayland-satellite ];
}
