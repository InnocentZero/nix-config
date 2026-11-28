#| # Browser sandboxes
#|
#| I run LibreWolf and Firefox from their upstream binaries. They ship their own NSS
#| trust roots, so the wrappers don’t need the host CA bundle. Nixpkgs source builds
#| use system NSS and p11-kit; check HTTPS and the trust provider before switching
#| variants.
#| I keep Tor Browser separate: it gets neither host font injection nor writable host
#| profile mounts. The sandbox isn’t an anonymity guarantee.
#|
{
  pkgs,
  lib,
  inputs,
  config,
  ...
}:
let
  mkNixPak = inputs.nixpak.lib.nixpak {
    inherit lib pkgs;
  };

  #| ## Extension policy
  #| Local overrides add the same starter extensions to fresh profiles without a
  #| global overlay or managed profile. LibreWolf also gets NoScript. AMO supplies
  #| the latest XPI, so policy is declarative but the downloaded version isn’t
  #| pinned.
  #|
  mkExtension = slug: {
    install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
    #| Install by policy, but allow the user to disable the extension.
    installation_mode = "normal_installed";
    private_browsing = true;
    updates_disabled = false;
  };

  commonExtensions = {
    "uBlock0@raymondhill.net" = mkExtension "ublock-origin";
    "addon@darkreader.org" = mkExtension "darkreader";
    "{d7742d87-e61d-4b78-b8a1-b469842139fa}" = mkExtension "vimium-ff";
  };

  librewolfPkg = pkgs.librewolf-bin.override {
    extraPolicies.ExtensionSettings = commonExtensions // {
      "{73a6fe31-595d-460b-a920-fcc0f8843232}" = mkExtension "noscript";
    };
  };

  firefoxPkg = pkgs.firefox-bin.override {
    extraPolicies.ExtensionSettings = commonExtensions;
  };
in
lib.mkMerge [
  # Librewolf
  {
    environment.systemPackages = [
      (mkNixPak {
        config =
          { pkgs, sloth, ... }:
          let
            appId = "io.gitlab.librewolf";
          in
          {
            app.package = librewolfPkg;
            flatpak.appId = appId;

            dbus.policies = {
              "org.freedesktop.FileManager1" = "talk";
              "org.freedesktop.portal.Desktop" = "talk";
              "org.a11y.Bus" = "talk";
              "org.gtk.vfs.*" = "talk";
              "${appId}" = "own";
              "${appId}.*" = "own";
              "io.gitlab.firefox.*" = "own";
              "org.mpris.MediaPlayer2.firefox.*" = "own";
            };

            gpu.enable = true;
            fonts = {
              enable = true;
              fonts = config.fonts.packages;
            };

            bubblewrap = {
              network = true;
              shareIpc = true;
              newSession = true;
              dieWithParent = true;

              bind.rw = [
                (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/librewolf"))
                (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/librewolf"))
                (sloth.mkdir (sloth.concat' sloth.xdgStateHome "/librewolf"))
                (sloth.mkdir (sloth.concat' sloth.xdgCacheHome "/librewolf"))
                # For document portal to actually work
                [
                  (sloth.concat [
                    sloth.runtimeDir
                    "/doc"
                    #| Expose only documents the portal granted to this app.
                    "/by-app"
                    "/${appId}"
                  ])
                  (sloth.concat' sloth.runtimeDir "/doc")
                ]
              ];

              apivfs = {
                proc = true;
                dev = true;
              };

              bind.dev = [
                "/dev/dri"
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
  # Firefox
  {
    environment.systemPackages = [
      (mkNixPak {
        config =
          { pkgs, sloth, ... }:
          let
            appId = "org.mozilla.firefox";
          in
          {
            #| ## Firefox desktop integration
            #| Pass the host font list and bundle tzdata with explicit `TZ` and
            #| `TZDIR` to avoid missing glyphs and wrong local times. Wayland,
            #| PipeWire, and the document portal cover capture and file access
            #| without X11 or a broad home mount.
            #|
            app.package = firefoxPkg;
            flatpak.appId = appId;

            dbus.policies = {
              "org.freedesktop.FileManager1" = "talk";
              "org.freedesktop.portal.Desktop" = "talk";
              "org.a11y.Bus" = "talk";
              "org.gtk.vfs.*" = "talk";
              "${appId}" = "own";
              "${appId}.*" = "own";
              "org.mpris.MediaPlayer2.firefox.*" = "own";
            };

            gpu.enable = true;
            fonts = {
              enable = true;
              fonts = config.fonts.packages;
            };

            timeZone = {
              enable = true;
              provider = "bundle";
              zone = config.time.timeZone;
            };

            bubblewrap = {
              network = true;
              shareIpc = true;
              newSession = true;
              dieWithParent = true;

              env = {
                TZ = config.time.timeZone;
                TZDIR = "${pkgs.tzdata}/share/zoneinfo";
              };

              bind.rw = [
                (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/mozilla"))
                (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/mozilla"))
                (sloth.mkdir (sloth.concat' sloth.xdgStateHome "/mozilla"))
                (sloth.mkdir (sloth.concat' sloth.xdgCacheHome "/mozilla"))
                # For document portal to actually work
                [
                  (sloth.concat [
                    sloth.runtimeDir
                    "/doc"
                    #| Expose only documents the portal granted to this app.
                    "/by-app"
                    "/${appId}"
                  ])
                  (sloth.concat' sloth.runtimeDir "/doc")
                ]
              ];

              apivfs = {
                proc = true;
                dev = true;
              };

              bind.dev = [
                "/dev/dri"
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
  # Tor browser
  {
    environment.systemPackages = [
      (mkNixPak {
        config = { pkgs, sloth, ... }: {
          #| Separate Tor profile and font policy; don’t inherit the daily browser
          #| grants.
          app.package = pkgs.tor-browser;

          flatpak.appId = "org.torproject.torbrowser";

          dbus.policies = {
            "org.freedesktop.FileManager1" = "talk";
            "org.a11y.Bus" = "talk";
            "org.gtk.vfs.*" = "talk";
          };

          gpu.enable = true;
          fonts.enable = false;

          bubblewrap = {
            network = true;
            shareIpc = true;
            newSession = true;
            dieWithParent = true;

            apivfs = {
              proc = true;
              dev = true;
            };

            bind.dev = [
              "/dev/dri"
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
