#| # LocalSend for nearby transfers
#|
#| I use LocalSend for quick LAN transfers and SSH or SFTPGo for long-lived access to
#| nixbox. The desktop app handles discovery without shipping a second CLI or
#| maintaining a custom Flutter build.
#| I pass the wrapped package straight to the NixOS program so only the sandboxed
#| copy is installed. It can use the network for LAN discovery, but file writes are
#| limited to app storage, Downloads, and portal grants.
#|
{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  mkNixPak = inputs.nixpak.lib.nixpak {
    inherit lib pkgs;
  };

  localsend =
    (mkNixPak {
      config =
        { pkgs, sloth, ... }:
        let
          appId = "org.localsend.localsend_app";
        in
        {
          app.package = pkgs.localsend;
          flatpak.appId = appId;

          dbus.policies = {
            "${appId}" = "own";
            "${appId}.*" = "own";
            "ca.desrt.dconf" = "talk";
            "org.freedesktop.FileManager1" = "talk";
            "org.freedesktop.Notifications" = "talk";
            "org.freedesktop.ScreenSaver" = "talk";
            "org.freedesktop.portal.Desktop" = "talk";
            "org.kde.StatusNotifierWatcher" = "talk";
          };

          gpu.enable = true;
          fonts.enable = true;
          etc.sslCertificates.enable = true;

          bubblewrap = {
            #| LAN discovery and transfers need the host network.
            network = true;
            shareIpc = true;
            newSession = true;
            dieWithParent = true;

            bind.rw = [
              (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/${appId}"))
              (sloth.mkdir (sloth.concat' sloth.xdgCacheHome "/${appId}"))
              (sloth.mkdir sloth.xdgDownloadDir)
              # For document portal to actually work
              [
                (sloth.concat [
                  sloth.runtimeDir
                  "/doc"
                  "/by-app"
                  "/${appId}"
                ])
                (sloth.concat' sloth.runtimeDir "/doc")
              ]
            ];

            bind.ro = [
              "/run/current-system/sw/share/icons"
            ];

            bind.dev = [
              "/dev/dri"
            ];

            sockets = {
              wayland = true;
            };
          };
        };
    }).config.env;
in
{
  #| Use the sandboxed package without installing an unwrapped copy.
  programs.localsend = {
    enable = true;
    openFirewall = true;
    package = localsend;
  };
}
