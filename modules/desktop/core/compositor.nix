#| # Niri session
#|
#| I start Niri from the first local console instead of from SSH or an existing
#| Wayland session. I use `xwayland-satellite` for programs that still need X11.
#|
{ pkgs, config, ... }:

{
  # start the niri compositor
  programs.niri.enable = true;
  userconfig.xdg.configFile."niri/config.kdl".source = ./config.kdl;

  # customize /etc/issue text in agetty
  #| **Embedded payload** (L1 is the first line after the opening delimiter):
  #| - **L1–L6:** Six-row NIXPAD login banner.
  environment.etc."issue".text = ''
    ███╗   ██╗██╗██╗  ██╗██████╗  █████╗ ██████╗
    ████╗  ██║██║╚██╗██╔╝██╔══██╗██╔══██╗██╔══██╗
    ██╔██╗ ██║██║ ╚███╔╝ ██████╔╝███████║██║  ██║
    ██║╚██╗██║██║ ██╔██╗ ██╔═══╝ ██╔══██║██║  ██║
    ██║ ╚████║██║██╔╝ ██╗██║     ██║  ██║██████╔╝
    ╚═╝  ╚═══╝╚═╝╚═╝  ╚═╝╚═╝     ╚═╝  ╚═╝╚═════╝
  '';

  # start niri after login in TTY1
  #| **Embedded payload** (L1 is the first line after the opening delimiter):
  #| - **L1:** Guard on `tty1` with no active `$WAYLAND_DISPLAY`.
  #| - **L2:** Start Niri via its login-session wrapper.
  #| - **L3:** Close guard so SSH and other TTYs stay plain shells.
  environment.loginShellInit = ''
    if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
      niri-session -l
    fi
  '';

  # Make niri inherit the full path
  systemd.user.services.niri.enableDefaultPath = false;

  # Add xwayland-satellite for xwayland integration
  environment.systemPackages = with pkgs; [
    xwayland-satellite
  ];

  # set the x11 socket
  userconfig.home.sessionVariables.XAUTHORITY = "/tmp/.X11-unix";
}
