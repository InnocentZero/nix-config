#| # Compose stacks and host jobs
#|
#| Keep service definitions in checked-in Compose files and put startup,
#| permissions, and maintenance jobs in Nix. That keeps the Compose files readable
#| and lets `nixos-rebuild switch` apply changes without rebooting the encrypted
#| server. Writable state stays under `~/docker`, outside the store.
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

  dockerRoot = "${config.my.user.home}/docker";

  #| ## AudioMuse plugin
  #| The pinned `.ndp` is installed by tmpfiles, not downloaded at startup. Navidrome
  #| serves the music tree; AudioMuse keeps analysis, plugin state, and caches
  #| separate from the library.
  #|
  audiomusePlugin = pkgs.fetchurl {
    url = "https://github.com/NeptuneHub/AudioMuse-AI-NV-plugin/releases/download/v12/audiomuseai.ndp";
    hash = "sha256-2oUSxPOy06WP6mEeOrNsetU+fdx8nZsWIxEBrpiAntg=";
  };

  #| ## Glance host metrics
  #| Collect host network and disk metrics from `sysinfo.nu` on a systemd timer so
  #| Glance doesn’t need a privileged container. Keep the JSON fields and dashboard
  #| template in sync. SMART tools alone don’t add disk-health metrics.
  #|
  #| - [ ] Make sysinfo check disk health
  glanceSysinfo = mkNuScript {
    file = ./compose/glance/sysinfo.nu;
    runtimeInputs = with pkgs; [
      iproute2
      netbird
      sysstat
      util-linux
    ];
  };

  #| ## Image update checks
  #| Probe manifests and digests in parallel instead of paging through every tag. Cup
  #| took about eight minutes on Immich’s PR tags and delayed `docker-update`. The
  #| replacement is a dashboard check, not an updater; failures report `unknown`, not
  #| up-to-date.
  #|
  glanceUpdates = mkNuScript {
    file = ./compose/glance/updates.nu;
    runtimeInputs = with pkgs; [
      docker
    ];
  };

  emptyUpdatesJson = pkgs.writeText "glance-updates-init.json" (
    builtins.toJSON {
      metrics = {
        monitored_images = 0;
        up_to_date = 0;
        updates_available = 0;
        unknown = 0;
      };
      images = [ ];
      last_updated = "1970-01-01T00:00:00Z";
    }
  );

  #| ## Storage and backups
  #| Split `~/docker` by lifecycle, then by service: config, durable data, state,
  #| cache, and user content. Tmpfiles prepares bind mounts. Check nested container
  #| UIDs when moving data; the parent directory’s owner is not enough.
  #|
  #| ## Remote file access
  #| Expose `content/` through SFTPGo without exposing service internals. Immich
  #| uploads and Paperless originals are read-only for regular users so renames or
  #| deletes don’t break application indexes. Restore the SFTPGo permissions as well
  #| as the binds.
  #|
  #| ## Paperless
  #| Keep intake writable and originals read-only. Atomic SFTP uploads keep Paperless
  #| from seeing partial files, and managing names in Paperless keeps its database in
  #| sync. Back up the database with its media.
  #|
  #| ## Immich
  #| Scan the existing photo tree in place and let Immich control new app uploads in
  #| a separate tree. Test scans and uploads independently, and back up both.
  #|
  dockerDirs = [
    dockerRoot
    # config
    "${dockerRoot}/config"
    "${dockerRoot}/config/audiomuse"
    "${dockerRoot}/config/ezbookkeeping"
    "${dockerRoot}/config/immich"
    "${dockerRoot}/config/jellyfin"
    "${dockerRoot}/config/kavita"
    "${dockerRoot}/config/miniflux"
    "${dockerRoot}/config/paperless"
    # data
    "${dockerRoot}/data"
    "${dockerRoot}/data/audiomuse"
    "${dockerRoot}/data/audiomuse/plugins-flask"
    "${dockerRoot}/data/audiomuse/plugins-worker"
    "${dockerRoot}/data/ezbookkeeping"
    "${dockerRoot}/data/ezbookkeeping/data"
    "${dockerRoot}/data/ezbookkeeping/storage"
    "${dockerRoot}/data/forgejo"
    "${dockerRoot}/data/immich"
    "${dockerRoot}/data/immich/encoded-video"
    "${dockerRoot}/data/immich/profile"
    "${dockerRoot}/data/immich/thumbs"
    "${dockerRoot}/data/miniflux"
    "${dockerRoot}/data/navidrome"
    "${dockerRoot}/data/navidrome/plugins"
    "${dockerRoot}/data/paperless"
    "${dockerRoot}/data/paperless/data"
    "${dockerRoot}/data/paperless/media"
    "${dockerRoot}/data/paperless/media/documents"
    "${dockerRoot}/data/paperless/media/documents/originals"
    "${dockerRoot}/data/radicale"
    "${dockerRoot}/data/readeck"
    "${dockerRoot}/data/sftpgo"
    # state
    "${dockerRoot}/state"
    "${dockerRoot}/state/glance"
    "${dockerRoot}/state/immich"
    "${dockerRoot}/state/immich/backups"
    "${dockerRoot}/state/paperless"
    "${dockerRoot}/state/paperless/export"
    "${dockerRoot}/state/sftpgo"
    "${dockerRoot}/state/sftpgo/backups"
    # cache
    "${dockerRoot}/cache"
    "${dockerRoot}/cache/audiomuse"
    "${dockerRoot}/cache/audiomuse/flask"
    "${dockerRoot}/cache/audiomuse/worker"
    "${dockerRoot}/cache/immich"
    "${dockerRoot}/cache/immich/model-cache"
    "${dockerRoot}/cache/immich/server-cache"
    "${dockerRoot}/cache/jellyfin"
    # content
    "${dockerRoot}/content"
    "${dockerRoot}/content/immich"
    "${dockerRoot}/content/immich/external"
    "${dockerRoot}/content/immich/uploads"
    "${dockerRoot}/content/immich/uploads/backups"
    "${dockerRoot}/content/immich/uploads/encoded-video"
    "${dockerRoot}/content/immich/uploads/profile"
    "${dockerRoot}/content/immich/uploads/thumbs"
    "${dockerRoot}/content/jellyfin"
    "${dockerRoot}/content/jellyfin/movies"
    "${dockerRoot}/content/jellyfin/reels"
    "${dockerRoot}/content/jellyfin/tv"
    "${dockerRoot}/content/kavita"
    "${dockerRoot}/content/kavita/books"
    "${dockerRoot}/content/kavita/manga"
    "${dockerRoot}/content/navidrome"
    "${dockerRoot}/content/paperless"
    "${dockerRoot}/content/paperless/consume"
    "${dockerRoot}/content/paperless/library"
  ];

  #| ## Radicale collections
  #| Seed named collections on a clean server and migrate through the client’s local
  #| mirror. Keep bcrypt authentication and track the current major tag rather than
  #| `latest`; check both DAV protocols after migrations.
  #|
  #| ## Applying stack changes
  #| Run the checked-in Compose YAML from the store; no mutable copies or translation
  #| to Nix. Systemd ordering waits for mounts, gives services time to come up, and
  #| restarts affected stacks when definitions change.
  #|
  projects = lib.genAttrs [
    "ezbookkeeping"
    "forgejo"
    "glance"
    "immich"
    "jellyfin"
    "kavita"
    "miniflux"
    "navidrome"
    "omniverse"
    "paperless"
    "radicale"
    "readeck"
    "sftpgo"
  ] (name: ./compose + "/${name}");

  composeServices = lib.mapAttrs' (
    name: directory:
    lib.nameValuePair "compose-${name}" {
      requires = [ "docker.service" ];
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      restartTriggers = [ directory ];
      unitConfig.RequiresMountsFor = [ config.my.user.home ];
      serviceConfig = {
        TimeoutStartSec = "15min";
      };
    }
  ) projects;
in
{
  imports = [ inputs.docker-compose-services.nixosModules.default ];

  virtualisation.docker.enable = true;
  dockerComposeServices.composeDirs = lib.attrValues projects;

  environment.systemPackages = [
    (mkNuScript {
      #| ## Backups
      #| Back up configs, durable data, and user content, plus consistent database
      #| dumps rather than raw live database files. Skip caches and test a restore
      #| separately from fresh bootstrap.
      #|
      file = ./docker-backup.nu;
      runtimeInputs = with pkgs; [
        coreutils
        docker
        findutils
        rsync
        sqlite
      ];
    })
    (mkNuScript {
      #| ## Deployments
      #| Keep `docker-update` an explicit per-stack action. A digest refresh and a
      #| major database upgrade aren’t interchangeable; a major upgrade needs its own
      #| backup and migration test.
      #|
      file = ./docker-update.nu;
      runtimeInputs = with pkgs; [
        coreutils
        docker
        systemd
      ];
    })
  ];

  systemd.tmpfiles.rules =
    (map (dir: "d ${dir} 0755 ${config.my.user.name} users -") dockerDirs)
    ++ [
      "d ${dockerRoot}/data/omniverse 0700 ${config.my.user.name} users -"
      "C+ ${dockerRoot}/data/navidrome/plugins/audiomuseai.ndp - - - - ${audiomusePlugin}"
      "z ${dockerRoot}/data/navidrome/plugins/audiomuseai.ndp 0644 ${config.my.user.name} users -"
      "C ${dockerRoot}/state/glance/updates.json - - - - ${emptyUpdatesJson}"
      "z ${dockerRoot}/state/glance/updates.json 0644 ${config.my.user.name} users -"
    ];

  #| Keep raw SFTP on the NetBird interface rather than publishing the container
  #| port.
  networking.firewall.interfaces.wt0.allowedTCPPorts = [ 2022 ];
  systemd.sockets.sftpgo-sftp = {
    listenStreams = [ "2022" ];
    wantedBy = [ "sockets.target" ];
  };

  systemd.timers = {
    glance-sysinfo = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "15s";
        OnUnitActiveSec = "1m";
      };
    };

    glance-updates = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "30s";
        OnUnitActiveSec = "6h";
      };
    };
  };

  systemd.services = composeServices // {
    sftpgo-sftp = {
      requires = [ "compose-sftpgo.service" ];
      after = [ "compose-sftpgo.service" ];
      serviceConfig = {
        ExecStart = "${pkgs.systemd}/lib/systemd/systemd-socket-proxyd 127.0.0.1:12022";
        DynamicUser = true;
        NoNewPrivileges = true;
        PrivateTmp = true;
      };
    };

    glance-sysinfo = {
      description = "Update Glance system info JSON";
      after = [ "network.target" ];
      before = [ "compose-glance.service" ];
      wantedBy = [ "compose-glance.service" ];
      unitConfig.RequiresMountsFor = [ config.my.user.home ];
      serviceConfig = {
        Type = "oneshot";
        UMask = "0022";
        ExecStart = "${lib.getExe glanceSysinfo} ${dockerRoot}/state/glance/sysinfo.json";
      };
    };

    glance-updates = {
      description = "Update Glance container updates JSON";
      wants = [ "network-online.target" ];
      after = [
        "docker.service"
        "network-online.target"
      ]
      ++ map (name: "compose-${name}.service") (lib.attrNames projects);
      wantedBy = [ "multi-user.target" ];
      unitConfig.RequiresMountsFor = [ config.my.user.home ];
      serviceConfig = {
        Type = "oneshot";
        UMask = "0022";
        ExecStart = "${lib.getExe glanceUpdates} ${dockerRoot}/state/glance/updates.json";
      };
    };
  };
}
