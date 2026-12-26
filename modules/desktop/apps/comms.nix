#| # Sandboxed messaging apps
#|
#| Sable, ElectronMail, and Signal in separate sandboxes.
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
in
lib.mkMerge [
  #| Matrix
  {
    environment.systemPackages = [
      (mkNixPak {
        config =
          { pkgs, sloth, ... }:
          let
            appName = "sable-next";
            appId = "moe.sable.client";
            dataHome = sloth.concat' sloth.xdgDataHome "/sable-next-data";
          in
          {
            app.package = pkgs."${appName}";
            #| Match the desktop/portal ID even though NixPak runs the package
            flatpak.appId = appId;

            dbus.policies = {
              "org.freedesktop.secrets" = "talk";
              "org.freedesktop.Notifications" = "talk";
              "org.kde.StatusNotifierWatcher" = "talk";
              "org.freedesktop.portal.Desktop" = "talk";
              "${appId}" = "own";
              "${appId}.*" = "own";
            };

            gpu.enable = true;
            fonts.enable = true;

            etc.sslCertificates.enable = true;

            bubblewrap = {
              network = true;
              shareIpc = true;
              newSession = true;
              dieWithParent = true;

              env.XDG_DATA_HOME = dataHome;

              bind.rw = [
                (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/${appId}"))
                (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/${appId}.electron"))
                (sloth.mkdir dataHome)
                (sloth.mkdir (sloth.concat' sloth.xdgStateHome "/${appId}"))
                (sloth.mkdir (sloth.concat' sloth.xdgCacheHome "/${appId}"))
                sloth.xdgDownloadDir
                #| For document portal to actually work
                [
                  (sloth.concat [
                    sloth.runtimeDir
                    "/doc"
                    #| Scope document access to grants for this app
                    "/by-app"
                    "/${appId}"
                  ])
                  (sloth.concat' sloth.runtimeDir "/doc")
                ]
              ];

              bind.dev = [
                "/dev"
              ];

              sockets = {
                pulse = true;
                pipewire = true;
                wayland = true;
              };
            };
          };
      }).config.env
    ];
  }
  #| Protonmail
  #| Additionally, add the following CSS:
  #|
  #| ```css
  #| @media only screen {
  #|   .editor-textarea {
  #|     background-image: linear-gradient(
  #|     to right,
  #|     transparent 0,
  #|     transparent calc(80ch - 1px),
  #|     rgb(255, 255, 255) calc(80ch - 1px),
  #|     rgb(255, 255, 255) 80ch,
  #|     transparent 80ch
  #|   );
  #|   background-repeat: no-repeat;
  #|   }
  #| }
  #| ```
  {
    userconfig.systemd.user.services.electron-mail-tray = {
      Unit = {
        Description = "ElectronMail tray";
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        #| ElectronMail uses its "Start minimized to tray" setting.
        ExecStart = "/run/current-system/sw/bin/electron-mail";
        Restart = "on-failure";
        RestartSec = "3s";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };

    environment.systemPackages = [
      (mkNixPak {
        config =
          { pkgs, sloth, ... }:
          let
            appName = "electron-mail";
            appId = "com.github.vladimiry.ElectronMail";
            tmpDir = sloth.concat' sloth.xdgCacheHome "/${appName}/tmp";
          in
          {
            app.package = pkgs."${appName}";
            #| Match the desktop/portal ID even though NixPak runs the package
            flatpak.appId = appId;

            dbus.policies = {
              "org.freedesktop.secrets" = "talk";
              "org.freedesktop.Notifications" = "talk";
              "ca.desrt.dconf" = "talk";
              "org.kde.StatusNotifierWatcher" = "talk";
              "org.freedesktop.portal.Desktop" = "talk";
              "${appId}" = "own";
              "${appId}.*" = "own";
            };

            gpu.enable = true;
            fonts.enable = true;

            bubblewrap = {
              network = true;
              shareIpc = true;
              newSession = true;
              dieWithParent = true;

              #| Let separate launches read the same Electron singleton socket
              env.TMPDIR = tmpDir;

              bind.rw = [
                (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/${appName}"))
                (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/${appName}"))
                (sloth.mkdir (sloth.concat' sloth.xdgStateHome "/${appName}"))
                (sloth.mkdir (sloth.concat' sloth.xdgCacheHome "/${appName}"))
                (sloth.mkdir tmpDir)
                sloth.xdgDownloadDir
                #| For document portal to actually work
                [
                  (sloth.concat [
                    sloth.runtimeDir
                    "/doc"
                    #| Scope document access to grants for this app
                    "/by-app"
                    "/${appId}"
                  ])
                  (sloth.concat' sloth.runtimeDir "/doc")
                ]
              ];

              bind.dev = [
                "/dev/dri"
              ];

              sockets = {
                pulse = true;
                wayland = true;
              };

              tmpfs = [ "/tmp" ];
            };
          };
      }).config.env
    ];
  }
  #| Signal
  {
    userconfig.systemd.user.services.signal-tray = {
      Unit = {
        Description = "Signal tray";
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "/run/current-system/sw/bin/signal-desktop --start-in-tray";
        Restart = "on-failure";
        RestartSec = "3s";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };

    environment.systemPackages = [
      (mkNixPak {
        config =
          { pkgs, sloth, ... }:
          let
            appId = "org.signal.Signal";
            tmpDir = sloth.concat' sloth.xdgCacheHome "/Signal/tmp";
          in
          {
            app.package = pkgs.signal-desktop;
            #| Match the desktop/portal ID even though NixPak runs the package
            flatpak.appId = appId;

            dbus.policies = {
              #| For power management, inhibiting sleep
              "org.freedesktop.PowerManagement" = "talk";
              "org.freedesktop.ScreenSaver" = "talk";
              "org.gnome.SessionManager" = "talk";

              #| Screenshare
              "org.freedesktop.portal.Desktop" = "talk";

              #| Secrets storage
              "org.freedesktop.secrets" = "talk";
              "org.kde.kwalletd6" = "talk";

              #| tray icons/notifs
              "com.canonical.AppMenu.Registrar" = "talk";
              "com.canonical.Unity" = "talk";
              "com.canonical.indicator.application" = "talk";
              "org.ayatana.indicator.application" = "talk";
              "org.gnome.Mutter.IdleMonitor" = "talk";
              "org.kde.StatusNotifierWatcher" = "talk";
            };

            gpu.enable = true;
            fonts.enable = true;

            bubblewrap = {
              network = true;
              shareIpc = true;
              newSession = true;
              dieWithParent = true;

              env.TMPDIR = tmpDir;

              bind.rw = [
                (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/Signal"))
                (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/Signal"))
                (sloth.mkdir (sloth.concat' sloth.xdgStateHome "/Signal"))
                (sloth.mkdir (sloth.concat' sloth.xdgCacheHome "/Signal"))
                #| For document portal to actually work
                [
                  (sloth.concat [
                    sloth.runtimeDir
                    "/doc"
                    #| Scope document access to grants for this app
                    "/by-app"
                    "/${appId}"
                  ])
                  (sloth.concat' sloth.runtimeDir "/doc")
                ]
                #| Signal creates a singleton socket in /tmp
                (sloth.mkdir tmpDir)
              ];

              bind.dev = [
                "/dev"
              ];

              sockets = {
                pulse = true;
                pipewire = true;
                wayland = true;
              };
            };
          };
      }).config.env
    ];
  }
]
