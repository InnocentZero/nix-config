#| # Steam compatibility sandbox
#|
#| Give Steam a fake home and grant it X11, Wayland, and broader device access than
#| ordinary apps because older games need them. The usual NixPak GPU option doesn’t
#| expose 32-bit OpenGL, so the wrapper binds the driver directory supplied by the
#| laptop’s 32-bit graphics setting.
#| I keep these exceptions local to Steam rather than extending them to other wrappers.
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
  steam =
    (mkNixPak {
      config = { pkgs, sloth, ... }: {
        app.package = pkgs.steam;
        flatpak.appId = "com.valvesoftware.Steam";

        dbus.policies = {
          "com.steampowered.*" = "own";
          "org.freedesktop.UDisks2" = "talk";
          "org.kde.StatusNotifierWatcher" = "talk";
          "org.freedesktop.UPower" = "talk";
          "org.freedesktop.ScreenSaver" = "talk";
          "org.freedesktop.PowerManagement" = "talk";
          "org.freedesktop.Notifications" = "talk";
          "org.gnome.SessionManager" = "talk";
        };

        gpu.enable = true;
        fonts.enable = true;

        etc.sslCertificates.enable = true;

        bubblewrap = {
          network = true;
          shareIpc = true;
          env.TZ = "Asia/Kolkata";

          bind.rw = [
            [
              (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/steamhome"))
              (sloth.mkdir sloth.homeDir)
            ]
            (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/Steam"))
            (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/applications"))
          ];

          bind.ro = [
            "/run/udev"
            #| Provide legacy 32-bit OpenGL without granting a writable driver mount.
            #|
            #| Upstream request: [NixPak #244](https://github.com/nixpak/nixpak/issues/244).
            "/run/opengl-driver-32"
            (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/icons"))
            [
              "${pkgs.tzdata}/share/zoneinfo"
              "/etc/zoneinfo"
            ]
          ];

          apivfs = {
            proc = true;
            dev = true;
          };

          bind.dev = [
            "/dev"
          ];

          sockets = {
            pulse = true;
            wayland = true;
            x11 = true;
          };

          tmpfs = [
            (sloth.mkdir "/tmp/steam")
          ];
        };
      };
    }).config.env;
in
{
  environment.systemPackages = [
    steam
    pkgs.steam-run
  ];
}
