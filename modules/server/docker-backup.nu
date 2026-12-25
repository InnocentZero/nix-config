# Back up Docker service configs, data, and content incrementally.
#
# Use a dedicated destination directory. The backup mirrors the source trees:
# files removed from the source can also be removed from the destination.
# PostgreSQL dumps go in db/; SQLite snapshots stay in their original relative
# locations. Check backup-info.json for the snapshot list and any warnings.
# The command asks for sudo if needed and exits nonzero if a snapshot is skipped
# or fails, even if the file sync completes.
@example "Preview a backup without writing to the destination" { docker-backup --dry-run /mnt/backups/nixbox-docker }
@example "Create or update a backup" { docker-backup /mnt/backups/nixbox-docker }
@example "Skip bulk media" { docker-backup --no-media /mnt/backups/nixbox-docker-light }
@example "Back up a custom source directory" { docker-backup --source /srv/docker /mnt/backups/server-docker }
def main [
  dest: string # Dedicated directory to create or update
  --source (-s): string = "/home/innocentzero/docker" # Directory containing config/, data/, and content/
  --no-media # Skip Jellyfin, Kavita, and Navidrome media under content/
  --dry-run (-n) # Preview changes without writing to the destination or dumping databases
] {
  let abs_dest = ($dest | path expand --no-symlink)
  let abs_src = ($source | path expand --no-symlink)
  if (^id -u) != "0" { elevate-backup $abs_src $abs_dest $no_media $dry_run }
  validate-backup-paths $abs_src $abs_dest

  let warnings = (run-backup $abs_src $abs_dest $no_media $dry_run)
  if ($warnings | is-not-empty) {
    print --stderr $"Completed with ($warnings | length) warning\(s\)."
    exit 1
  }
}

def elevate-backup [abs_src: string abs_dest: string no_media: bool dry_run: bool] {
  let forward = (
    [$abs_dest "--source" $abs_src]
    ++ (if $no_media { ["--no-media"] } else { [] })
    ++ (if $dry_run { ["--dry-run"] } else { [] })
  )
  let code = try {
    ^/run/wrappers/bin/sudo docker-backup ...$forward
    0
  } catch {|err|
    $err.exit_code? | default 1
  }
  exit $code
}

def validate-backup-paths [abs_src: string abs_dest: string] {
  if not ($abs_src | path exists) {
    print --stderr $"Error: source Docker directory '($abs_src)' does not exist. Use --source to specify it."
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
    print --stderr $"Error: unsafe backup destination '($abs_dest)'. Choose a dedicated directory outside the source tree."
    exit 1
  }
}

def run-backup [abs_src: string abs_dest: string no_media: bool dry_run: bool] {
  let mode = if $dry_run { "Dry run" } else { "Backup" }
  print $"==> ($mode): ($abs_src) → ($abs_dest)"
  let plan = (plan-backup $abs_src $abs_dest $no_media)
  let owner = (backup-owner)
  let stage_root = (mktemp --directory --tmpdir docker-backup.XXXXXX)
  let warnings = try {
    perform-backup $abs_src $abs_dest $plan $stage_root $owner $no_media $dry_run
  } catch {|err|
    rm --recursive --force --permanent $stage_root
    error make $err
  }
  rm --recursive --force --permanent $stage_root
  $warnings
}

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

const SQLITE_TEMP_EXCLUDES = [
  "*-wal"
  "*-shm"
  "*-journal"
]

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

const CONTENT_MEDIA_EXCLUDES = [
  "/jellyfin/"
  "/kavita/"
  "/navidrome/"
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

def plan-backup [abs_src: string abs_dest: string no_media: bool] {
  let base_flags = (detect-rsync-flags $abs_dest)
  let discovered = (discover-containers $"($abs_src)/data")
  let data_excludes = ([...$DATA_EXCLUDES ...$discovered.raw_db_excludes ...$SQLITE_TEMP_EXCLUDES] | uniq)
  let config_excludes = ([...$CONFIG_EXCLUDES ...$SQLITE_TEMP_EXCLUDES] | uniq)
  let media_excludes = if $no_media { $CONTENT_MEDIA_EXCLUDES } else { [] }
  let content_excludes = ([...$CONTENT_BASE_EXCLUDES ...$media_excludes] | uniq)

  let config_sqlite = (find-sqlite-dbs $"($abs_src)/config" $config_excludes)
  let data_sqlite = (find-sqlite-dbs $"($abs_src)/data" $data_excludes)
  {
    base_flags: $base_flags
    postgres: $discovered.postgres
    data_excludes: $data_excludes
    config_excludes: $config_excludes
    content_excludes: $content_excludes
    config_sqlite: $config_sqlite
    data_sqlite: $data_sqlite
  }
}

def backup-owner [] {
  if ($env.SUDO_UID? | is-not-empty) and ($env.SUDO_GID? | is-not-empty) {
    $"($env.SUDO_UID):($env.SUDO_GID)"
  } else {
    ""
  }
}

def perform-backup [
  abs_src: string
  abs_dest: string
  plan: record
  stage_root: string
  caller_owner: string
  no_media: bool
  dry_run: bool
] {
  if not $dry_run {
    mkdir ($abs_dest | path join "db")
    try-chown $caller_owner $abs_dest
    try-chown $caller_owner $"($abs_dest)/db"
  }

  print "==> Snapshotting databases (DB-first for consistency)..."
  let postgres = (snapshot-postgres $plan.postgres $abs_dest $caller_owner $dry_run)
  let sqlite = (snapshot-sqlite $abs_src $plan $stage_root $dry_run)
  let warnings = ($postgres.warnings ++ $sqlite.warnings)

  sync-backup-trees $abs_src $abs_dest $plan $sqlite $stage_root $dry_run

  if $dry_run {
    print $"==> Dry run complete for: ($abs_dest)"
  } else {
    write-backup-info $abs_src $abs_dest $caller_owner $no_media $postgres $sqlite $warnings
  }
  $warnings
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
    ["-rltD" "--modify-window=2" "--human-readable"]
  } else {
    ["-aH" "--numeric-ids" "--human-readable"]
  }
}

def discover-containers [data_root: string] {
  let listed = (^docker ps -a --format "{{.ID}}" | complete)
  if $listed.exit_code != 0 {
    error make {msg: $"docker ps failed: ($listed.stderr | str trim)"}
  }
  let ids = ($listed.stdout | lines)
  if ($ids | is-empty) {
    return {postgres: [] raw_db_excludes: []}
  }

  let inspection = (^docker container inspect ...$ids | complete)
  if $inspection.exit_code != 0 {
    error make {msg: $"docker container inspect failed: ($inspection.stderr | str trim)"}
  }
  let inspected = ($inspection.stdout | from json)
  let data_prefix = $"($data_root)/"

  let postgres = (
    $inspected
    | where ($it.Config.Image? | default "" | str lowercase) =~ '(^|/)postgres(:|@|$)'
    | each {|container| postgres-container $container }
    | sort-by name
  )

  let raw_db_excludes = (
    $inspected
    | where ($it.Config.Image? | default "" | str lowercase) =~ '(^|/)(postgres|valkey|redis|mariadb|mysql|mongo)(:|@|$)'
    | each {
      get -o Mounts
      | default []
      | where Type? == "bind"
      | get -o Source
      | compact
      | where { str starts-with $data_prefix }
      | path relative-to $data_root
      | where { is-not-empty }
      | each { $"/($in)/" }
    }
    | flatten
    | uniq
  )

  {
    postgres: $postgres
    raw_db_excludes: $raw_db_excludes
  }
}

const SQLITE_MAGIC = 0x[53 51 4c 69 74 65 20 66 6f 72 6d 61 74 20 33] # "SQLite format 3"

def find-sqlite-dbs [root_dir: string excludes: list<string>] {
  if not ($root_dir | path exists) {
    return []
  }

  let anchored_dirs = (
    $excludes
    | where ($it | str starts-with "/") and ($it | str ends-with "/") and (not ($it | str contains "*"))
    | each {|pattern| $"($root_dir)($pattern | str trim --right --char '/')" }
  )

  let prune_terms = (
    ($anchored_dirs | each { prepend "-path" })
    ++ [["-name" ".Radicale.cache"] ["-path" $"($root_dir)/forgejo/git"]]
  )

  let prune_expr = (
    $prune_terms
    | each { prepend "-o" }
    | flatten
    | skip 1
  )

  let candidates = (
    ^find $root_dir "(" ...$prune_expr ")" -prune -o -type f "(" -name "*.db" -o -name "*.sqlite" -o -name "*.sqlite3" ")" -size +99c -print
    | lines
    | where { str trim | is-not-empty }
    | sort
  )

  $candidates
  | where {|file| (open --raw $file | bytes at 0..<15 | into binary) == $SQLITE_MAGIC }
  | path relative-to $root_dir
}

def postgres-container [container: record]: nothing -> record {
  let name = ($container.Name | str trim --left --char "/")
  let env_map = (parse-env-map ($container.Config?.Env? | default []))
  let user = ($env_map.POSTGRES_USER? | default "postgres")
  {
    name: $name
    running: ($container.State?.Running? | default false)
    user: $user
    db: ($env_map.POSTGRES_DB? | default $user)
    dump_file: $"($name | str replace --regex '-postgres$' '').sql.gz"
  }
}

def try-chown [owner: string target: string] {
  if ($owner | is-not-empty) {
    try { ^chown $owner $target } catch { }
  }
}

def snapshot-postgres [containers: list<record> abs_dest: string owner: string dry_run: bool] {
  let results = ($containers | each {|pg| snapshot-postgres-container $pg $abs_dest $owner $dry_run })
  {
    manifest: ($results | get -o manifest | compact)
    warnings: ($results | get -o warning | compact)
  }
}

def snapshot-sqlite [abs_src: string plan: record stage_root: string dry_run: bool] {
  let config_sqlite = $plan.config_sqlite
  let data_sqlite = $plan.data_sqlite
  if $dry_run {
    for rel in $config_sqlite {
      print $"  -> [dry-run] SQLite snapshot: config/($rel)"
    }
    for rel in $data_sqlite {
      print $"  -> [dry-run] SQLite snapshot: data/($rel)"
    }
    {
      config_rels: $config_sqlite
      data_rels: $data_sqlite
      manifest: (($config_sqlite | each { $"config/($in)" }) ++ ($data_sqlite | each { $"data/($in)" }))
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
}

def sync-backup-trees [abs_src: string abs_dest: string plan: record sqlite_state: record stage_root: string dry_run: bool] {
  sync-tree "config" $"($abs_src)/config" $"($abs_dest)/config" $plan.base_flags $plan.config_excludes $sqlite_state.config_rels $"($stage_root)/sqlite/config" $dry_run
  sync-tree "data" $"($abs_src)/data" $"($abs_dest)/data" $plan.base_flags $plan.data_excludes $sqlite_state.data_rels $"($stage_root)/sqlite/data" $dry_run
  sync-tree "content" $"($abs_src)/content" $"($abs_dest)/content" $plan.base_flags $plan.content_excludes [] "" $dry_run
}

def write-backup-info [
  abs_src: string
  abs_dest: string
  caller_owner: string
  no_media: bool
  postgres: record
  sqlite: record
  warnings: list<string>
] {
  try-chown $caller_owner $"($abs_dest)/config"
  try-chown $caller_owner $"($abs_dest)/data"
  try-chown $caller_owner $"($abs_dest)/content"

  let info_path = $"($abs_dest)/backup-info.json"
  let info_tmp = $"($abs_dest)/.backup-info.json.tmp"
  {
    timestamp: (date now | date to-timezone UTC | format date "%Y-%m-%dT%H:%M:%SZ")
    source: $abs_src
    include_media: (not $no_media)
    postgres_dumps: $postgres.manifest
    sqlite_snapshots: $sqlite.manifest
    warnings: $warnings
  }
  | to json --indent 2
  | save --force $info_tmp
  try-chown $caller_owner $info_tmp
  mv --force $info_tmp $info_path

  let total_size = (du --all $abs_dest | get 0.physical)
  let status = if ($warnings | is-empty) { "Backup complete" } else { "Backup written with warnings" }
  print $"==> ($status): ($abs_dest) \(($total_size)\)"
  print $"    Backup details: ($info_path)"
}

def parse-env-map [env_list: list<string>] {
  $env_list
  | each {|entry| parse-env-entry $entry }
  | transpose -r
  | get -o 0
  | default {}
}

def snapshot-postgres-container [pg: record abs_dest: string caller_owner: string dry_run: bool] {
  if $dry_run {
    let state = if $pg.running { "running" } else { "STOPPED" }
    print $"  -> [dry-run] Postgres ($pg.name) \(($pg.db), ($state)\) -> db/($pg.dump_file)"
    if $pg.running {
      {manifest: null warning: null}
    } else {
      {manifest: null warning: $"Postgres container '($pg.name)' is not running"}
    }
  } else if (not $pg.running) {
    let msg = $"Postgres container '($pg.name)' is not running; skipped db/($pg.dump_file)"
    print --stderr $"Warning: ($msg)"
    {manifest: null warning: $msg}
  } else {
    print $"  -> Postgres dump: ($pg.name) \(($pg.db)\) -> db/($pg.dump_file)"
    let final_dump = $"($abs_dest)/db/($pg.dump_file)"
    let tmp_dump = $"($abs_dest)/db/.($pg.dump_file).tmp"
    try {
      ^docker exec $pg.name pg_dump -Z 6 --clean --if-exists $"--dbname=($pg.db)" $"--username=($pg.user)" o> $tmp_dump
      let dump_size = (ls --all $tmp_dump | get 0.size)
      if $dump_size < 32b {
        error make {msg: $"empty dump produced for ($pg.name)"}
      }
      try { ^chmod 0600 $tmp_dump } catch { }
      try-chown $caller_owner $tmp_dump
      mv --force $tmp_dump $final_dump
      {
        manifest: {
          container: $pg.name
          database: $pg.db
          file: $"db/($pg.dump_file)"
          size_bytes: $dump_size
        }
        warning: null
      }
    } catch {|err|
      rm --force --permanent $tmp_dump
      let msg = $"Failed to dump Postgres '($pg.name)': ($err.msg)"
      print --stderr $"Error: ($msg)"
      {manifest: null warning: $msg}
    }
  }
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
    | each {|entry| stage-sqlite-db $role $root_dir $stage_root $entry.item $entry.index }
  )

  {
    staged_rels: ($results | get -o rel | compact)
    manifest: ($results | get -o manifest | compact)
    warnings: ($results | get -o warning | compact)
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
    $sqlite_rel_paths | each { $"/($in)" }
  }

  let exclude_flags = (
    ($excludes ++ $active_sqlite_excludes)
    | uniq
    | each { $"--exclude=($in)" }
  )

  let mode_flags = if $dry_run {
    ["--dry-run" "--itemize-changes"]
  } else {
    []
  }

  ^rsync ...$base_flags ...$mode_flags --delete ...$exclude_flags $"($src_dir)/" $"($dst_dir)/"

  if not $dry_run {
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

def parse-env-entry [entry: string]: nothing -> any {
  let pair = ($entry | split row --number 2 "=")
  if $pair.1? == null { return null }
  {key: $pair.0 val: $pair.1}
}

def stage-sqlite-db [role: string root_dir: string stage_root: string rel: string index: int]: nothing -> record {
  let label = $"($role)/($rel)"
  let src = ($root_dir | path join $rel)
  let tmp_db = ($stage_root | path join $"sqlite-tmp-($role)-($index).db")
  let dst = ($stage_root | path join "sqlite" $role $rel)

  print $"  -> SQLite snapshot: ($label)"
  try {
    mkdir ($dst | path dirname)
    ^sqlite3 $src ".timeout 30000" $".backup ($tmp_db)"
    try { ^chmod $"--reference=($src)" $tmp_db } catch { }
    try { ^chown $"--reference=($src)" $tmp_db } catch { }
    mv --force $tmp_db $dst
    {rel: $rel manifest: $label warning: null}
  } catch {|err|
    rm --force --permanent $tmp_db
    let msg = $"Failed to snapshot SQLite '($label)': ($err.msg)"
    print --stderr $"Error: ($msg)"
    {rel: null manifest: null warning: $msg}
  }
}
