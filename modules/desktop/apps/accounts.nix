#| # Offline calendars, tasks, and contacts
#|
#| I keep my calendar, task, and contact tools offline. Todoman, Khal, and
#| Khard work on local copies, so I can use them without reaching Radicale
#| or giving each tool access to the network or my whole home directory.
#| `pimsync` is the only one that connects to Radicale on nixbox.
#|
#|  For sync, I enter the password in Zenity rather than relying on Bitwarden
#|  or putting credentials in Nix, since my password is something I remember anyways.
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
  xdg = config.userconfig.xdg;
  calPath = "${xdg.dataHome}/Calendars";
  cardPath = "${xdg.dataHome}/Contacts";
  #| Share one offline sandbox policy; each tool adds only the DAV directories it needs.
  mkPimPak =
    {
      name,
      package,
      binPath ? null,
      extraRw ? [ ],
      ro ? [ ],
      env ? { },
    }:
    (mkNixPak {
      config =
        #| Resolve sandbox home and XDG paths at launch, not while building.
        { sloth, ... }:
        {
          app = {
            inherit package;
          }
          // lib.optionalAttrs (binPath != null) { inherit binPath; };

          dbus.enable = false;

          bubblewrap = {
            network = false;
            shareIpc = false;
            dieWithParent = true;
            #| Keep terminal job control working inside the sandbox.
            sharePgid = true;

            bind = {
              rw = [
                (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/${name}"))
                (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/${name}"))
                (sloth.mkdir (sloth.concat' sloth.xdgStateHome "/${name}"))
                (sloth.mkdir (sloth.concat' sloth.xdgCacheHome "/${name}"))
              ]
              ++ map sloth.mkdir extraRw;

              inherit ro;

              dev = [
                "/dev/pts"
              ];
            };

            inherit env;

            tmpfs = [
              (sloth.mkdir "/tmp/${name}")
            ];
          };
        };
    }).config.env;
  todoman = mkPimPak {
    name = "todoman";
    package = pkgs.todoman;
    extraRw = [ calPath ];
  };
  khal = mkPimPak {
    name = "khal";
    package = pkgs.khal;
    binPath = "/bin/khal";
    extraRw = [
      calPath
      cardPath
    ];
    #| Expose the named time zones Khal needs to resolve `TZ`.
    ro = [ "/etc/zoneinfo" ];
    env = {
      #| Set the host time zone explicitly because the sandbox changes how `/etc/localtime` appears.
      #| NixPak bind-mounts /etc/localtime as a regular file instead of a symlink (nixpak#205)
      TZ = config.time.timeZone;
    };
  };
  khard = mkPimPak {
    name = "khard";
    package = pkgs.khard;
    extraRw = [ cardPath ];
  };
  #| Keep sync permissions separate from the offline editors.
  #| If sync returns HTTP 502 after a rebuild, check Radicale and Caddy before loosening the sandbox.
  pimsync =
    (mkNixPak {
      config =
        #| Resolve sandbox home and XDG paths at launch, not while building.
        { sloth, ... }:
        let
          appId = "nl.whynothugo.pimsync";
        in
        {
          app.package = pkgs.pimsync;
          flatpak.appId = appId;

          #| Zenity runs inside the sandbox, so grant its bus names here.
          dbus.policies = {
            "${appId}" = "own";
            "${appId}.*" = "own";
            "org.gnome.Zenity" = "own";
            "org.gnome.Zenity.*" = "own";
            "ca.desrt.dconf" = "talk";
            "org.freedesktop.portal.Desktop" = "talk";
          };

          gpu.enable = true;
          fonts.enable = true;
          #| Expose the CA bundle for rustls initialization; this does not turn HTTP into HTTPS.
          etc.sslCertificates.enable = true;

          bubblewrap = {
            network = true;
            shareIpc = true;
            dieWithParent = true;
            #| Keep terminal job control working inside the sandbox.
            sharePgid = true;

            bind = {
              rw = [
                (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/pimsync"))
                (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/pimsync"))
                (sloth.mkdir (sloth.concat' sloth.xdgStateHome "/pimsync"))
                (sloth.mkdir (sloth.concat' sloth.xdgCacheHome "/pimsync"))
                (sloth.mkdir calPath)
                (sloth.mkdir cardPath)
              ];

              ro = [
                "/run/current-system/sw/share/icons"
              ];

              dev = [
                "/dev/dri"
                "/dev/pts"
              ];
            };

            #| Let the in-sandbox password dialog open a window.
            sockets.wayland = true;

            tmpfs = [
              (sloth.mkdir "/tmp/pimsync")
            ];
          };
        };
    }).config.env;
  davRemote = {
    url = "http://radicale.nixbox.netbird.cloud";
    userName = config.my.user.name;
    passwordCommand = [
      (lib.getExe pkgs.zenity)
      "--password"
    ];
  };
  caldavAccount = {
    basePath = calPath;
    accounts.cal = {
      local.type = "filesystem";
      remote = davRemote // {
        type = "caldav";
      };
    };
  };
  carddavAccount = {
    basePath = cardPath;
    accounts.card = {
      local.type = "filesystem";
      remote = davRemote // {
        type = "carddav";
      };
    };
  };
  pimsyncSettings = {
    enable = true;
    #| Sync all discovered collections without maintaining a separate list.
    extraPairDirectives = [
      {
        name = "collections";
        params = [ "all" ];
      }
    ];
  };
in
{
  userconfig = {
    programs = {
      todoman = {
        package = todoman;
        enable = true;
        glob = "cal/*";
      };

      khal = {
        package = khal;
        enable = true;
        #| Display events in the host time zone and use it for events without one.
        locale = {
          local_timezone = config.time.timeZone;
          default_timezone = config.time.timeZone;
        };
      };

      khard = {
        package = khard;
        enable = true;
        settings = {
          "contact table" = {
            display = "formatted_name";
            group_by_addressbook = "no";
          };
          general = {
            default_action = "list";
            #| Use bare Neovim so contact edits don’t depend on host plugins or write ShaDa state.
            editor = [
              (lib.getExe pkgs.neovim)
              "-u"
              "NONE"
              "-i"
              "NONE"
            ];
          };
        };
      };

      pimsync = {
        package = pimsync;
        enable = true;
      };
    };

    accounts = {
      #| Add client settings without replacing the local and remote endpoints.
      calendar = lib.recursiveUpdate caldavAccount {
        accounts.cal.khal = {
          enable = true;
          type = "discover";
        };
        accounts.cal.pimsync = pimsyncSettings;
      };

      contact = lib.recursiveUpdate carddavAccount {
        #| Use the synced `Contacts` collection for birthdays in Khal.
        accounts.card.khal = {
          enable = true;
          collections = [ "Contacts" ];
        };
        accounts.card.khard = {
          enable = true;
          type = "discover";
        };
        accounts.card.pimsync = pimsyncSettings;
      };
    };
  };
}
