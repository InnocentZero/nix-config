def collect-flacs [targets: list<string>]: nothing -> list<string> {
  $targets
  | each { |t|
    let expanded = ($t | path expand)
    if not ($expanded | path exists) {
      print --stderr $"Warning: path not found: ($t)"
      []
    } else if ($expanded | path type) == "dir" {
      ^fd --type file --extension flac --no-ignore -- . $expanded
      | lines
      | where ($it | str trim | is-not-empty)
      | sort
    } else if ($expanded | str lowercase | str ends-with ".flac") {
      [$expanded]
    } else {
      print --stderr $"Warning: skipping non-FLAC file: ($t)"
      []
    }
  }
  | flatten
  | uniq
}

# Convert FLAC files or folders to Opus in parallel while preserving tags and cover art
def main [
  ...targets: string        # FLAC files or directories to convert recursively
  --bitrate (-b): int = 128 # Target VBR bitrate in kbps
  --delete (-d)             # Delete original .flac after successful conversion
  --force (-f)              # Overwrite existing .opus files
] {
  if ($targets | is-empty) {
    print "Usage: flac2opus [--bitrate 128] [--delete] [--force] <file-or-dir>..."
    return
  }

  let files = (collect-flacs $targets)
  if ($files | is-empty) {
    print "No FLAC files found."
    return
  }

  print $"==> Converting ($files | length) FLAC file\(s\) to ($bitrate) kbps Opus..."

  let results = (
    $files
    | par-each { |src|
      let out = ($src | path parse | update extension "opus" | path join)
      if ($out | path exists) and (not $force) {
        print $"  [skip] ($out | path basename) already exists"
        { status: "skipped", src_bytes: 0, out_bytes: 0, file: $src }
      } else {
        let tmp = $"($out).part"
        let src_bytes = (ls --all $src | get 0.size | into int)
        let res = (^opusenc --quiet --bitrate ($bitrate | into string) $src $tmp | complete)
        if $res.exit_code != 0 or (not ($tmp | path exists)) {
          rm -f $tmp
          let err = ($res.stderr | str trim)
          print --stderr $"  [fail] ($src): ($err)"
          { status: "failed", src_bytes: 0, out_bytes: 0, file: $src }
        } else {
          let out_bytes = (ls --all $tmp | get 0.size | into int)
          if $out_bytes == 0 {
            rm -f $tmp
            print --stderr $"  [fail] ($src): empty output"
            { status: "failed", src_bytes: 0, out_bytes: 0, file: $src }
          } else {
            mv -f $tmp $out
            if $delete {
              rm -f $src
            }
            print $"  [ok]   ($src | path basename) -> ($out | path basename)"
            { status: "ok", src_bytes: $src_bytes, out_bytes: $out_bytes, file: $src }
          }
        }
      }
    }
  )

  let ok = ($results | where status == "ok")
  let skipped = ($results | where status == "skipped" | length)
  let failed = ($results | where status == "failed")

  if ($ok | is-not-empty) {
    let in_bytes = ($ok | get src_bytes | math sum)
    let out_bytes = ($ok | get out_bytes | math sum)
    let total_in = ($in_bytes | into filesize)
    let total_out = ($out_bytes | into filesize)
    let saved = (($in_bytes - $out_bytes) | into filesize)
    print $"==> Converted ($ok | length) file\(s\): ($total_in) -> ($total_out) \(saved ($saved)\)"
  }
  if $skipped > 0 {
    print $"==> Skipped ($skipped) existing file\(s\) \(use --force to overwrite\)."
  }
  if ($failed | is-not-empty) {
    print --stderr $"==> Failed on ($failed | length) file\(s\)."
    exit 1
  }
}
