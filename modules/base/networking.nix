#| # Shared networking
#|
#| I put NetBird, split DNS, and network tools in `base` so both hosts get the same
#| setup without pulling desktop networking onto the server. Waypipe belongs here
#| because it runs at both ends of SSH.
#|
{
  config,
  lib,
  pkgs,
  ...
}:

{
  #| NetBird enrollment and wildcard DNS labels are set up separately
  services.netbird.enable = true;

  #| This is only there on nixpad, since nixbox sets it to be false
  userconfig.systemd.user.services.netbird-tray =
    lib.mkIf config.services.netbird.ui.enable
      {
        Unit = {
          Description = "NetBird tray";
          After = [ "graphical-session.target" ];
          PartOf = [ "graphical-session.target" ];
        };
        Service = {
          ExecStart = "/run/current-system/sw/bin/netbird-ui";
          Environment = "WEBKIT_DISABLE_DMABUF_RENDERER=1";
          Restart = "on-failure";
          RestartSec = "3s";
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };

  #| Resolve NetBird domains through split DNS without routing all DNS there
  services.resolved.enable = true;

  environment.systemPackages = with pkgs; [
    bind
    netcat-gnu
    inetutils
    nmap
    tcpdump
    traceroute
    wget
    curl

    rsync
    waypipe
  ];
}
