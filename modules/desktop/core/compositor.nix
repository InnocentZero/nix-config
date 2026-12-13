#| # Niri session
#|
#| Start Niri from the first local console instead of from SSH or an existing
#| Wayland session. Use `xwayland-satellite` for programs that still need X11.
#|
{ pkgs, ... }:

{
  #| start the niri compositor
  programs.niri.enable = true;
  userconfig.xdg.configFile."niri/config.kdl".source = ./config.kdl;

  #| customize /etc/issue text in agetty
  environment.etc."issue".text = ''
    ███╗   ██╗██╗██╗  ██╗██████╗  █████╗ ██████╗
    ████╗  ██║██║╚██╗██╔╝██╔══██╗██╔══██╗██╔══██╗
    ██╔██╗ ██║██║ ╚███╔╝ ██████╔╝███████║██║  ██║
    ██║╚██╗██║██║ ██╔██╗ ██╔═══╝ ██╔══██║██║  ██║
    ██║ ╚████║██║██╔╝ ██╗██║     ██║  ██║██████╔╝
    ╚═╝  ╚═══╝╚═╝╚═╝  ╚═╝╚═╝     ╚═╝  ╚═╝╚═════╝
  '';

  # start niri after login in TTY1
  environment.loginShellInit = ''
    if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
      niri-session -l
    fi
  '';

  #| Make niri inherit the full path
  systemd.user.services.niri.enableDefaultPath = false;

  #| Add xwayland-satellite for xwayland integration
  environment.systemPackages = with pkgs; [
    xwayland-satellite
  ];

  #| set the x11 socket
  userconfig.home.sessionVariables.XAUTHORITY = "/tmp/.X11-unix";
}
