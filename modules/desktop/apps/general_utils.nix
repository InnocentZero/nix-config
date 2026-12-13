#| # Sandboxed desktop utilities
#|
#| Sandbox document viewing, notes, image editing, and video playback separately so
#| each gets the files and desktop access it needs. Celluloid keeps networking for
#| online playback; the local editors and viewers stay offline
#|
{
  pkgs,
  lib,
  inputs,
  ...
}:

let
  mkNixPak = inputs.nixpak.lib.nixpak {
    inherit lib pkgs;
  };

  #| D-Bus opens the picker; this mount exposes only files granted to the app.
  documentPortalMount = sloth: appId: [
    (sloth.concat' sloth.runtimeDir "/doc/by-app/${appId}")
    (sloth.concat' sloth.runtimeDir "/doc")
  ];
in
{
  environment.systemPackages = [
    #| Document viewer
    (mkNixPak {
      config =
        { pkgs, sloth, ... }:
        let
          appId = "org.gnome.Papers";
        in
        {
          app.package = pkgs.papers;
          flatpak.appId = appId;

          dbus.policies = {
            "${appId}" = "own";
            "${appId}.*" = "own";
            "org.gtk.vfs.*" = "talk";
            "ca.desrt.dconf" = "talk";
            "org.freedesktop.DBus" = "talk";
            "org.freedesktop.portal.Desktop" = "talk";
          };

          gpu.enable = true;
          fonts.enable = true;

          bubblewrap = {
            network = false;
            shareIpc = true;

            bind.rw = [
              (documentPortalMount sloth appId)
              (sloth.concat' sloth.runtimeDir "/gvfsd")
              (sloth.concat' sloth.runtimeDir "/gvfs")
            ];

            bind.ro = [
              "/run/current-system/sw/share/icons"
              "/run/media"
            ];

            bind.dev = [
              "/dev/dri"
            ];

            sockets = {
              pulse = true;
              wayland = true;
              x11 = true;
            };

            tmpfs = [
              (sloth.mkdir "/tmp/papers")
            ];
          };
        };
    }).config.env

    #| Note taking
    (mkNixPak {
      config =
        { pkgs, sloth, ... }:
        let
          appId = "com.github.flxzt.rnote";
        in
        {
          app.package = pkgs.rnote;
          app.binPath = "/bin/rnote";
          flatpak.appId = appId;

          dbus.policies = {
            "${appId}" = "own";
            "${appId}.*" = "own";
            "org.gtk.vfs.*" = "talk";
            "ca.desrt.dconf" = "talk";
            "org.freedesktop.DBus" = "talk";
            "org.freedesktop.portal.Desktop" = "talk";
          };

          gpu.enable = true;
          fonts.enable = true;

          bubblewrap = {
            network = false;
            shareIpc = true;

            bind.rw = [
              (documentPortalMount sloth appId)
              (sloth.concat' sloth.runtimeDir "/gvfsd")
              [
                (sloth.mkdir (sloth.concat' sloth.homeDir "/Documents/rnote"))
                (sloth.concat' sloth.homeDir "/Documents")
              ]
              [
                (sloth.mkdir (sloth.concat' sloth.homeDir "/Pictures/rnote"))
                (sloth.concat' sloth.homeDir "/Pictures")
              ]
              [
                (sloth.mkdir (sloth.concat' sloth.homeDir "/Desktop/rnote"))
                (sloth.concat' sloth.homeDir "/Desktop")
              ]
            ];

            bind.ro = [
              "/run/current-system/sw/share/icons"
            ];

            bind.dev = [
              "/dev/dri"
            ];

            sockets = {
              pulse = true;
              wayland = true;
              x11 = true;
            };

            tmpfs = [
              (sloth.mkdir "/tmp/rnote")
            ];
          };
        };
    }).config.env

    #| Media viewer
    (mkNixPak {
      config =
        { pkgs, sloth, ... }:
        let
          appId = "io.github.celluloid_player.Celluloid";
        in
        {
          #| Keep network access for video streams and yt-dlp
          app.package = pkgs.celluloid;
          flatpak.appId = appId;

          dbus.policies = {
            "${appId}" = "own";
            "${appId}.*" = "own";
            "org.gtk.vfs.*" = "talk";
            "ca.desrt.dconf" = "talk";
            "org.freedesktop.DBus" = "talk";
            "org.freedesktop.portal.Desktop" = "talk";
          };

          gpu.enable = true;
          fonts.enable = true;

          bubblewrap = {
            #| For letting yt-dlp work nicely and letting me watch yt videos locally
            network = true;
            shareIpc = true;

            bind.rw = [
              (documentPortalMount sloth appId)
              (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/celluloid"))
              (sloth.concat' sloth.runtimeDir "/gvfsd")
              (sloth.concat' sloth.runtimeDir "/gvfs")
            ];

            bind.ro = [
              "/run/current-system/sw/share/icons"
            ];

            bind.dev = [
              "/dev/dri"
            ];

            sockets = {
              pulse = true;
              wayland = true;
              x11 = true;
            };

            env = {
              "YT_DLP_JS_RUNTIME" = "deno";
            };

            tmpfs = [
              (sloth.mkdir "/tmp/celluloid")
            ];
          };
        };
    }).config.env

    #| Image editor and art stuff
    (mkNixPak {
      config =
        { pkgs, sloth, ... }:
        let
          appId = "com.github.PintaProject.Pinta";
        in
        {
          app.package = pkgs.pinta;
          flatpak.appId = appId;

          dbus.policies = {
            "${appId}" = "own";
            "${appId}.*" = "own";
            "org.gtk.vfs.*" = "talk";
            "ca.desrt.dconf" = "talk";
            "org.freedesktop.DBus" = "talk";
            "org.freedesktop.portal.Desktop" = "talk";
          };

          gpu.enable = true;
          fonts.enable = true;

          bubblewrap = {
            network = false;
            shareIpc = true;

            bind.rw = [
              (documentPortalMount sloth appId)
              (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/Pinta"))
              (sloth.concat' sloth.runtimeDir "/gvfsd")
              (sloth.concat' sloth.runtimeDir "/gvfs")
            ];

            bind.ro = [
              "/run/current-system/sw/share/icons"
            ];

            bind.dev = [
              "/dev/dri"
            ];

            sockets = {
              pulse = true;
              wayland = true;
              x11 = true;
            };

            tmpfs = [
              (sloth.mkdir "/tmp/pinta")
            ];
          };
        };
    }).config.env
  ];
}
