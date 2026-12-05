#| # On-demand media tools
#|
#| I run interactive tools on nixbox next to the media files and forward the windows
#| with Waypipe. That avoids copying the library to the laptop or running the tools
#| as daemons; shared libraries stay in Compose.
#|
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  inherit
    (
      (import (inputs.self + "/lib/scripts.nix") {
        inherit pkgs lib;
      })
    )
    mkNuScript
    ;

  xdg = config.userconfig.xdg;
  beetsDataDir = "${xdg.dataHome}/beets";
  beetsStateDir = "${xdg.stateHome}/beets";
  calibreConfigDir = "${xdg.configHome}/calibre";
  calibreCacheDir = "${xdg.cacheHome}/calibre";
  calibreDataDir = "${xdg.dataHome}/calibre";

  #| ## Calibre plugin
  #| Pin the FanFicFare ZIP so activation doesn’t fetch it over the network. Keep the
  #| plugin in Calibre, where metadata is curated before export to Kavita; only set
  #| the default library path if it’s unset.
  #|
  fanficfarePlugin = pkgs.fetchurl {
    url = "https://github.com/JimmXinu/FanFicFare/releases/download/v4.63.0/FanFicFarePlugin-v4.63.0.zip";
    hash = "sha256-drqxwoE6RqHig4U1ylyyCYf9vcxAnRPA3MnY0yVMy+Y=";
  };
in
{
  environment.systemPackages = with pkgs; [
    calibre
    hakuneko
    handbrake
    nicotine-plus
    (mkNuScript {
      #| ## FLAC conversion
      #| Convert only FLAC inputs in parallel and rename finished encodes from a
      #| temporary file. Existing outputs and originals stay untouched unless
      #| explicitly requested.
      #|
      file = ./flac2opus.nu;
      runtimeInputs = [
        fd
        opus-tools
      ];
    })
    (mkNuScript {
      #| ## Per-command Tor proxy
      #| Proxy only the requested command. ProxyChains compatibility depends on the
      #| binary and transport; it is not a system-wide routing policy.
      #|
      file = ./tor-run.nu;
      runtimeInputs = [
        coreutils
        proxychains-ng
      ];
    })
    (mkNuScript {
      #| ## Music download staging
      #| Stage tagged downloads in timestamped folders so they don’t overwrite the
      #| library. Check the tags before Beets imports them; re-encoding won’t improve
      #| source quality.
      #|
      file = ./ytm-dl.nu;
      runtimeInputs = [
        yt-dlp
      ];
    })
  ];

  systemd.user.tmpfiles.rules = [
    "d ${beetsDataDir} 0755 - - -"
    "d ${beetsStateDir} 0755 - - -"
    "d ${calibreDataDir} 0755 - - -"
  ];

  userconfig = {
    #| ## Music import
    #| Beets handles tags, naming, and resume state; Navidrome just serves the
    #| library. Use track artists for compilations, a `Singles` fallback, and
    #| `%aunique{}` to avoid album collisions.
    #|
    programs.beets = {
      enable = true;
      settings = {
        directory = "${config.my.user.home}/docker/content/navidrome";
        library = "${beetsDataDir}/library.db";
        statefile = "${beetsStateDir}/state.pickle";
        plugins = [
          "musicbrainz"
          "fromfilename"
          "fetchart"
          "embedart"
        ];

        fetchart.auto = true;
        embedart.auto = true;

        paths = {
          default = "$albumartist/$album%aunique{}/$track $title";
          singleton = "$artist/%if{$album,$album,Singles}/$title";
          comp = "$artist/$album%aunique{}/$track $title";
        };
      };
    };

    home = {
      sessionVariables = {
        CALIBRE_CONFIG_DIRECTORY = calibreConfigDir;
        CALIBRE_CACHE_DIRECTORY = calibreCacheDir;
      };

      activation.calibreSetup =
        inputs.home-manager.lib.hm.dag.entryAfter [ "writeBoundary" ]
          #| **Embedded payload** (L1 is the first line after the opening delimiter):
          #| - **L1:** Ensure default Calibre library dir exists (even before tmpfiles runs).
          #| - **L2:** Invoke `calibre-debug` via HM's `run` helper (respects dry-run).
          #| - **L3:** Pass `CALIBRE_CONFIG_DIRECTORY`.
          #| - **L4:** Pass `CALIBRE_CACHE_DIRECTORY`.
          #| - **L5:** Run inline Python inside pinned Calibre's interpreter.
          #| - **L6:** Import Calibre's `prefs` API.
          #| - **L7:** Check whether `library_path` is still unset.
          #| - **L8:** Default `library_path` to `calibreDataDir` without clobbering existing choices.
          #| - **L9:** Close inline Python argument.
          #| - **L10:** Second `run` command for plugin installation.
          #| - **L11:** Pass `CALIBRE_CONFIG_DIRECTORY`.
          #| - **L12:** Pass `CALIBRE_CACHE_DIRECTORY`.
          #| - **L13:** Install pinned FanFicFare ZIP into Calibre's writable config dir.
          ''
            run mkdir -p "${calibreDataDir}"
            run env \
              CALIBRE_CONFIG_DIRECTORY="${calibreConfigDir}" \
              CALIBRE_CACHE_DIRECTORY="${calibreCacheDir}" \
              ${pkgs.calibre}/bin/calibre-debug -c '
            from calibre.utils.config import prefs
            if not prefs["library_path"]:
                prefs["library_path"] = "${calibreDataDir}"
            '
            run env \
              CALIBRE_CONFIG_DIRECTORY="${calibreConfigDir}" \
              CALIBRE_CACHE_DIRECTORY="${calibreCacheDir}" \
              ${pkgs.calibre}/bin/calibre-customize --add-plugin ${fanficfarePlugin}
          '';
    };
  };
}
