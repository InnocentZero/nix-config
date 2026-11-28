const SQLITE_MAGIC = 0x[53 51 4c 69 74 65 20 66 6f 72 6d 61 74 20 33] # "SQLite format 3"

const CONFIG_EXCLUDES = [
  "/jellyfin/cache/"
  "/jellyfin/log/"
  "/jellyfin/metadata/"
  "/jellyfin/transcodes/"
  "/kavita/backups/"
  "/kavita/cache/"
  "/kavita/logs/"
  "/kavita/temp/"
]

const DATA_EXCLUDES = [
  # Raw live database & broker directories (Postgres is pg_dumped; Valkey is ephemeral)
  "/audiomuse/postgres/"
  "/immich/postgres/"
  "/immich/valkey/"
  "/miniflux/postgres/"
  "/paperless/postgres/"
  "/paperless/valkey/"
  # Regenerable Immich derivatives (originals live in content/immich; avatars in profile/ are kept)
  "/immich/encoded-video/"
  "/immich/thumbs/"
  # Regenerable Paperless indexes/thumbnails & mountpoint stub (originals live in content/paperless/library)
  "/paperless/data/celerybeat-schedule*"
  "/paperless/data/index/"
  "/paperless/data/log/"
  "/paperless/media/documents/originals/"
  "/paperless/media/documents/thumbnails/"
  # Regenerable Forgejo search indexes, queues, sessions, and logs (git repos, app.ini, DB & SSH keys are kept)
  "/forgejo/gitea/indexers/"
  "/forgejo/gitea/log/"
  "/forgejo/gitea/queues/"
  "/forgejo/gitea/sessions/"
  "/forgejo/gitea/tmp/"
  # Regenerable Navidrome cache & Nix-managed plugin binary
  "/navidrome/cache/"
  "/navidrome/plugins/audiomuseai.ndp"
  # Ephemeral Radicale locks/cache
  ".Radicale.cache/"
  ".Radicale.lock"
  ".Radicale.tmp-*"
]

const CONTENT_BASE_EXCLUDES = [
  # Empty host mountpoint stubs inside Immich's upload root
  "/immich/uploads/backups/"
  "/immich/uploads/encoded-video/"
  "/immich/uploads/profile/"
  "/immich/uploads/thumbs/"
  # In-flight SFTPGo atomic upload temp files
  ".sftpgo.upload.*"
]

const CONTENT_MEDIA_EXCLUDES = [
  "/jellyfin/"
  "/kavita/"
  "/navidrome/"
]

const SQLITE_TEMP_EXCLUDES = [
  "*-wal"
  "*-shm"
  "*-journal"
]

def parse-env-map [env_list: list<string>] {
  $env_list
  | each { |entry|
    let idx = ($entry | str index-of "=")
    if $idx >= 0 {
      {
        key: ($entry | str substring 0..<$idx)
        val: ($entry | str substring ($idx + 1)..)
      }
    } else {
      null
    }
  }
  | compact
  | transpose -r -d
}

def discover-containers [data_root: string] {
  let ids = (
    ^docker ps -a --format "{{.ID}}"
    | lines
    | where ($it | str trim | is-not-empty)
  )
  if ($ids | is-empty) {
    return { postgres: [], raw_db_excludes: [] }
  }

  let inspected = (^docker container inspect ...$ids | from json)
  let data_prefix = $"($data_root)/"

  let postgres = (
    $inspected
    | where { |c|
      let img = ($c.Config.Image? | default "" | str lowercase)
      $img =~ '(^|/)postgres(:|@|$)'
    }
    | each { |c|
      let name = ($c.Name | str trim --left --char "/")
      let env_map = (parse-env-map ($c.Config.Env? | default []))
      let pg_user = ($env_map.POSTGRES_USER? | default "postgres")
      let pg_db = ($env_map.POSTGRES_DB? | default $pg_user)
      let base = ($name | str replace --regex '-postgres$' '')
      {
        name: $name
        running: ($c.State.Running? | default false)
        user: $pg_user
        db: $pg_db
        dump_file: $"($base).sql.gz"
      }
    }
    | sort-by name
  )

  let raw_db_excludes = (
    $inspected
    | where { |c|
      let img = ($c.Config.Image? | default "" | str lowercase)
      $img =~ '(^|/)(postgres|valkey|redis|mariadb|mysql|mongo)(:|@|$)'
    }
    | each { |c|
      $c.Mounts?
      | default []
      | where ($it.Type? | default "") == "bind"
      | each { |m| $m.Source? | default "" }
      | where ($it | str starts-with $data_prefix)
      | each { |src|
        let rel = ($src | str substring ($data_prefix | str length).. | str trim --char "/")
        if ($rel | is-not-empty) { $"/($rel)/" } else { null }
      }
      | compact
    }
    | flatten
    | uniq
  )

  {
    postgres: $postgres
    raw_db_excludes: $raw_db_excludes
  }
}

def find-sqlite-dbs [root_dir: string, excludes: list<string>] {
  if not ($root_dir | path exists) {
    return []
  }

  let anchored_dirs = (
    $excludes
    | where ($it | str starts-with "/") and ($it | str ends-with "/") and (not ($it | str contains "*"))
    | each { |p| $"($root_dir)($p | str trim --right --char '/')" }
  )

  let prune_terms = (
    ($anchored_dirs | each { |d| ["-path", $d] })
    ++ [["-name", ".Radicale.cache"], ["-path", $"($root_dir)/forgejo/git"]]
  )

  let prune_expr = (
    $prune_terms
    | enumerate
    | each { |it|
      if $it.index == 0 { $it.item } else { ["-o"] ++ $it.item }
    }
    | flatten
  )

  let candidates = (
    ^find $root_dir "(" ...$prune_expr ")" -prune -o -type f "(" -name "*.db" -o -name "*.sqlite" -o -name "*.sqlite3" ")" -size +99c -print
    | lines
    | where ($it | str trim | is-not-empty)
    | sort
  )

  let prefix = $"($root_dir)/"
  $candidates
  | where { |f|
    (^head -c 15 $f | into binary) == $SQLITE_MAGIC
  }
  | each { |f| $f | str substring ($prefix | str length).. }
}

def stage-sqlite-dbs [
  role: string
  root_dir: string
  rel_paths: list<string>
  stage_root: string
] {
  let results = (
    $rel_paths
    | enumerate
    | each { |it|
      let rel = $it.item
      let src = $"($root_dir)/($rel)"
      let tmp_db = $"($stage_root)/sqlite-tmp-($role)-($it.index).db"
      let dst = $"($stage_root)/sqlite/($role)/($rel)"

      print $"  -> SQLite snapshot: ($role)/($rel)"
      try {
        mkdir ($dst | path dirname)
        ^sqlite3 $src ".timeout 30000" $".backup ($tmp_db)"
        try { ^chmod $"--reference=($src)" $tmp_db } catch { }
        try { ^chown $"--reference=($src)" $tmp_db } catch { }
        ^mv -f $tmp_db $dst
        { rel: $rel, manifest: $"($role)/($rel)", warning: null }
      } catch { |err|
        ^rm -f $tmp_db
        let msg = $"Failed to snapshot SQLite '($role)/($rel)': ($err.msg)"
        print --stderr $"Error: ($msg)"
        { rel: null, manifest: null, warning: $msg }
      }
    }
  )

  {
    staged_rels: ($results | each { |r| $r.rel } | compact)
    manifest: ($results | each { |r| $r.manifest } | compact)
    warnings: ($results | each { |r| $r.warning } | compact)
  }
}

def detect-rsync-flags [dest_dir: string] {
  mut probe = $dest_dir
  while (not ($probe | path exists)) and ($probe != "/") {
    $probe = ($probe | path dirname)
  }
  let fs_type = (
    try {
      ^stat -f -c "%T" $probe | str trim | str lowercase
    } catch {
      "unknown"
    }
  )

  if $fs_type in ["msdos" "vfat" "exfat" "ntfs" "fuseblk"] {
    ["-rltD", "--modify-window=2", "--human-readable"]
  } else {
    ["-aH", "--numeric-ids", "--human-readable"]
  }
}

def try-chown [owner: string, target: string] {
  if ($owner | is-not-empty) {
    try { ^chown $owner $target } catch { }
  }
}

def sync-tree [
  label: string
  src_dir: string
  dst_dir: string
  base_flags: list<string>
  excludes: list<string>
  sqlite_rel_paths: list<string>
  staged_sqlite_dir: string
  dry_run: bool
] {
  if not ($src_dir | path exists) {
    return
  }

  print $"==> Syncing ($label)/..."
  if not $dry_run {
    mkdir $dst_dir
  }

  # In live runs, exclude active SQLite files during the main rsync pass (without
  # --delete-excluded, so deleted DBs are still pruned while active DBs are updated
  # cleanly from staged .backup snapshots right below).
  let active_sqlite_excludes = if $dry_run {
    []
  } else {
    $sqlite_rel_paths | each { |rel| $"/($rel)" }
  }

  let exclude_flags = (
    ($excludes ++ $active_sqlite_excludes)
    | uniq
    | each { |pat| $"--exclude=($pat)" }
  )

  let mode_flags = if $dry_run {
    ["--dry-run", "--itemize-changes"]
  } else {
    []
  }

  ^rsync ...$base_flags ...$mode_flags --delete ...$exclude_flags $"($src_dir)/" $"($dst_dir)/"

  if (not $dry_run) and ($sqlite_rel_paths | is-not-empty) {
    for rel in $sqlite_rel_paths {
      let staged_file = $"($staged_sqlite_dir)/($rel)"
      let dst_file = $"($dst_dir)/($rel)"
      if ($staged_file | path exists) {
        mkdir ($dst_file | path dirname)
        ^rsync ...$base_flags --inplace $staged_file $dst_file
      }
    }
  }
}

# Smart incremental backup of nixbox Docker data, configs, databases, and content
def main [
  dest: string                                     # Destination directory for the incremental backup
  --source (-s): string = "/home/innocentzero/docker" # Source Docker XDG root directory
  --no-media                                       # Skip bulk media in content/ (jellyfin, kavita, navidrome)
  --dry-run (-n)                                   # Preview what would be backed up without modifying destination
] {
  let abs_dest = ($dest | path expand --no-symlink)
  let abs_src = ($source | path expand --no-symlink)

  if (^id -u | str trim) != "0" {
    let forward = (
      [$abs_dest, "--source", $abs_src]
      ++ (if $no_media { ["--no-media"] } else { [] })
      ++ (if $dry_run { ["--dry-run"] } else { [] })
    )
    let code = try {
      ^/run/wrappers/bin/sudo docker-backup ...$forward
      0
    } catch { |err|
      $err.exit_code? | default 1
    }
    exit $code
  }

  if not ($abs_src | path exists) {
    print --stderr $"Error: source Docker directory '($abs_src)' does not exist."
    exit 1
  }

  let forbidden = [
    "/"
    "/boot"
    "/etc"
    "/home"
    "/nix"
    "/root"
    "/run"
    "/tmp"
    "/usr"
    "/var"
    ($abs_src | path dirname)
    $abs_src
  ]
  if ($abs_dest in $forbidden) or ($abs_dest | str starts-with $"($abs_src)/") {
    print --stderr $"Error: unsafe backup destination '($abs_dest)'."
    exit 1
  }

  let caller_owner = if (($env.SUDO_UID? | default "") | is-not-empty) and (($env.SUDO_GID? | default "") | is-not-empty) {
    $"($env.SUDO_UID):($env.SUDO_GID)"
  } else {
    ""
  }

  let base_flags = (detect-rsync-flags $abs_dest)
  let discovered = (discover-containers $"($abs_src)/data")
  let data_excludes = ($DATA_EXCLUDES ++ $discovered.raw_db_excludes ++ $SQLITE_TEMP_EXCLUDES | uniq)
  let config_excludes = ($CONFIG_EXCLUDES ++ $SQLITE_TEMP_EXCLUDES | uniq)
  let content_excludes = (
    $CONTENT_BASE_EXCLUDES
    ++ (if $no_media { $CONTENT_MEDIA_EXCLUDES } else { [] })
    | uniq
  )

  let config_sqlite = (find-sqlite-dbs $"($abs_src)/config" $config_excludes)
  let data_sqlite = (find-sqlite-dbs $"($abs_src)/data" $data_excludes)

  let stage_root = (^mktemp -d -t docker-backup.XXXXXX | str trim)

  let result = try {
    if not $dry_run {
      mkdir $abs_dest $"($abs_dest)/db"
      try-chown $caller_owner $abs_dest
      try-chown $caller_owner $"($abs_dest)/db"
    }

    print "==> Snapshotting databases (DB-first for consistency)..."
    let pg_results = (
      $discovered.postgres
      | each { |pg|
        if $dry_run {
          let state = if $pg.running { "running" } else { "STOPPED" }
          print $"  -> [dry-run] Postgres ($pg.name) \(($pg.db), ($state)\) -> db/($pg.dump_file)"
          if $pg.running {
            { manifest: null, warning: null }
          } else {
            { manifest: null, warning: $"Postgres container '($pg.name)' is not running" }
          }
        } else if (not $pg.running) {
          let msg = $"Postgres container '($pg.name)' is not running; skipped db/($pg.dump_file)"
          print --stderr $"Warning: ($msg)"
          { manifest: null, warning: $msg }
        } else {
          print $"  -> Postgres dump: ($pg.name) \(($pg.db)\) -> db/($pg.dump_file)"
          let final_dump = $"($abs_dest)/db/($pg.dump_file)"
          let tmp_dump = $"($abs_dest)/db/.($pg.dump_file).tmp"
          try {
            ^docker exec $pg.name pg_dump -Z 6 --clean --if-exists $"--dbname=($pg.db)" $"--username=($pg.user)" o> $tmp_dump
            let dump_size = (ls --all $tmp_dump | get 0.size | into int)
            if $dump_size < 32 {
              error make { msg: $"empty dump produced for ($pg.name)" }
            }
            try { ^chmod 0600 $tmp_dump } catch { }
            try-chown $caller_owner $tmp_dump
            ^mv -f $tmp_dump $final_dump
            {
              manifest: {
                container: $pg.name
                database: $pg.db
                file: $"db/($pg.dump_file)"
                size_bytes: $dump_size
              }
              warning: null
            }
          } catch { |err|
            ^rm -f $tmp_dump
            let msg = $"Failed to dump Postgres '($pg.name)': ($err.msg)"
            print --stderr $"Error: ($msg)"
            { manifest: null, warning: $msg }
          }
        }
      }
    )
    let pg_manifest = ($pg_results | each { |r| $r.manifest } | compact)
    let pg_warnings = ($pg_results | each { |r| $r.warning } | compact)

    let sqlite_state = if $dry_run {
      for rel in $config_sqlite {
        print $"  -> [dry-run] SQLite snapshot: config/($rel)"
      }
      for rel in $data_sqlite {
        print $"  -> [dry-run] SQLite snapshot: data/($rel)"
      }
      {
        config_rels: $config_sqlite
        data_rels: $data_sqlite
        manifest: (($config_sqlite | each { |r| $"config/($r)" }) ++ ($data_sqlite | each { |r| $"data/($r)" }))
        warnings: []
      }
    } else {
      let c = (stage-sqlite-dbs "config" $"($abs_src)/config" $config_sqlite $stage_root)
      let d = (stage-sqlite-dbs "data" $"($abs_src)/data" $data_sqlite $stage_root)
      {
        config_rels: $c.staged_rels
        data_rels: $d.staged_rels
        manifest: ($c.manifest ++ $d.manifest)
        warnings: ($c.warnings ++ $d.warnings)
      }
    }

    let warnings = ($pg_warnings ++ $sqlite_state.warnings)

    sync-tree "config" $"($abs_src)/config" $"($abs_dest)/config" $base_flags $config_excludes $sqlite_state.config_rels $"($stage_root)/sqlite/config" $dry_run
    sync-tree "data" $"($abs_src)/data" $"($abs_dest)/data" $base_flags $data_excludes $sqlite_state.data_rels $"($stage_root)/sqlite/data" $dry_run
    sync-tree "content" $"($abs_src)/content" $"($abs_dest)/content" $base_flags $content_excludes [] "" $dry_run

    if not $dry_run {
      try-chown $caller_owner $"($abs_dest)/config"
      try-chown $caller_owner $"($abs_dest)/data"
      try-chown $caller_owner $"($abs_dest)/content"

      let info_path = $"($abs_dest)/backup-info.json"
      let info_tmp = $"($abs_dest)/.backup-info.json.tmp"
      {
        timestamp: (date now | date to-timezone UTC | format date "%Y-%m-%dT%H:%M:%SZ")
        source: $abs_src
        include_media: (not $no_media)
        postgres_dumps: $pg_manifest
        sqlite_snapshots: $sqlite_state.manifest
        warnings: $warnings
      }
      | to json --indent 2
      | save --force $info_tmp
      try-chown $caller_owner $info_tmp
      ^mv -f $info_tmp $info_path

      let total_size = (^du -sh $abs_dest | split row "\t" | first | str trim)
      print $"==> Backup complete: ($abs_dest) \(($total_size)\)"
    } else {
      print $"==> Dry run complete for: ($abs_dest)"
    }

    $warnings
  } catch { |err|
    ^rm -rf $stage_root
    error make $err
  }

  ^rm -rf $stage_root

  if ($result | is-not-empty) {
    print --stderr $"Completed with ($result | length) warning\(s\)."
    exit 1
  }
}
