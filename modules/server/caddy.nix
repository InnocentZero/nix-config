#| # Private web proxy
#|
#| I put web apps behind Caddy on NetBird and bind their Compose backends to
#| loopback. Direct container port publishing can bypass host firewall input rules.
#| Raw SFTP uses a separate socket proxy so it stays native SFTP.
#| I use private HTTP here. NetBird encrypts traffic between peers, but the browser
#| still doesn’t see HTTPS or grant a secure context.
#|
{
  services.caddy = {
    enable = true;
    configFile = ./Caddyfile;
    #| Let the server firewall restrict ingress to NetBird instead of opening Caddy
    #| on every interface. HTTP is allowed only on wt0 by the host's NetBird firewall
    #| rules.
    openFirewall = false;
  };
}
