#| # Shared networking
#|
#| I put NetBird, split DNS, and network tools in `base` so both hosts get the same
#| setup without pulling desktop networking onto the server. Waypipe belongs here
#| because it runs at both ends of SSH.
#|
{ pkgs, ... }:

{
  #| NetBird enrollment and wildcard DNS labels are set up separately.
  services.netbird.enable = true;
  #| Resolve NetBird domains through split DNS without routing all DNS there.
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
