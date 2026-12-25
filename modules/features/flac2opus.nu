# Convert FLAC files to Opus in parallel
#
# Directories are searched recursively. Each .opus file is written next to
# its source. Conversion failures exit with status 1.
@example "Convert a single track" { flac2opus "track.flac" }
@example "Convert an album directory at 96 kbps" { flac2opus --bitrate 96 "Album Name" }
def main [
  ...targets: string # FLAC files or directories to search recursively
  --bitrate (-b): int = 128 # Target variable bitrate in kbps
  --delete (-d) # Delete each source after its output is successfully written
  --force (-f) # Replace existing .opus files
] {
  if ($targets | is-empty) {
    return (help main)
  }

  let files = (collect-flacs $targets)
  if ($files | is-empty) {
    print "No FLAC files found."
    return
  }

  print $"==> Converting ($files | length) FLAC file\(s\) to ($bitrate) kbps Opus..."

  let results = $files | par-each {|src| convert-flac $src $bitrate $delete $force }

  let ok = ($results | where status == "ok")
  let skipped = ($results | where status == "skipped" | length)
  let failed = ($results | where status == "failed")

  if ($ok | is-not-empty) {
    let total_in = ($ok | get src_bytes | math sum)
    let total_out = ($ok | get out_bytes | math sum)
    let saved = ($total_in - $total_out)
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

def collect-flacs [targets: list<string>]: nothing -> list<string> {
  $targets
  | each {|target| collect-target-flacs $target }
  | flatten
  | uniq
}

def convert-flac [src: string bitrate: int delete: bool force: bool]: nothing -> record {
  let out = ($src | path parse | update extension "opus" | path join)
  if ($out | path exists) and (not $force) {
    print $"  [skip] ($out | path basename) already exists"
    return {status: "skipped" src_bytes: 0b out_bytes: 0b file: $src}
  }

  let tmp = $"($out).part"
  let src_bytes = (ls --all $src | get 0.size)
  let res = (^opusenc --quiet --bitrate $bitrate $src $tmp | complete)
  if $res.exit_code != 0 or (not ($tmp | path exists)) {
    return (conversion-failed $src $tmp ($res.stderr | str trim))
  }

  let out_bytes = (ls --all $tmp | get 0.size)
  if $out_bytes == 0b {
    return (conversion-failed $src $tmp "empty output")
  }

  mv -f $tmp $out
  if $delete {
    rm -f $src
  }
  print $"  [ok]   ($src | path basename) -> ($out | path basename)"
  {status: "ok" src_bytes: $src_bytes out_bytes: $out_bytes file: $src}
}

def conversion-failed [src: string tmp: string reason: string]: nothing -> record {
  rm -f $tmp
  print --stderr $"  [fail] ($src): ($reason)"
  {status: "failed" src_bytes: 0b out_bytes: 0b file: $src}
}

def collect-target-flacs [target: string]: nothing -> list<string> {
  let expanded = ($target | path expand)
  if not ($expanded | path exists) {
    print --stderr $"Warning: path not found: ($target)"
    return []
  }

  if ($expanded | path type) == "dir" {
    return (^fd --type file --extension flac --no-ignore -- . $expanded | lines)
  }

  if ($expanded | str lowercase | str ends-with ".flac") {
    return [$expanded]
  }

  print --stderr $"Warning: skipping non-FLAC file: ($target)"
  []
}
