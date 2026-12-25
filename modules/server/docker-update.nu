# Refresh running Docker Compose stacks.
#
# With no stack names, update every running stack. After updating, prune
# dangling images and refresh Glance. Failed stack updates exit nonzero.
# Each selected stack updates all its enabled Compose services using their
# configured image tags. This does not check compatibility or migrate databases.
@example "Update every running stack" { docker-update }
@example "Update only the Glance stack" { docker-update glance }
@example "Update two named stacks" { docker-update immich paperless }
def main [
  ...targets: string # Running Compose stack names (default: all running stacks)
] {
  if (^id -u) != "0" { elevate-update $targets }

  let stacks = (select-stacks (list-stacks) $targets)
  if ($stacks | is-empty) {
    print "No matching running Compose stacks found."
    return
  }

  let failed = ($stacks | each {|stack| update-stack $stack } | compact)
  refresh-after-update

  if ($failed | is-not-empty) {
    print --stderr $"Failed stacks: ($failed | str join ', ')"
    exit 1
  }
}

def elevate-update [targets: list<string>] {
  let code = try {
    ^/run/wrappers/bin/sudo docker-update ...$targets
    0
  } catch {|err|
    $err.exit_code? | default 1
  }
  exit $code
}

def list-stacks [] {
  let listing = (^docker compose ls --format json | complete)
  if $listing.exit_code != 0 {
    error make {msg: $"docker compose ls failed: ($listing.stderr | str trim)"}
  }
  $listing.stdout | from json
}

def select-stacks [running: list<record> targets: list<string>]: nothing -> list<record> {
  if ($targets | is-empty) { return $running }

  let running_names = ($running | get -o Name)
  for name in ($targets | where $it not-in $running_names) {
    print --stderr $"Warning: running Compose stack '($name)' not found."
  }
  $running | where Name in $targets
}

def update-stack [stack: record]: nothing -> any {
  print $"==> Updating ($stack.Name)..."
  let file_flags = ($stack.ConfigFiles | compose-file-flags)
  try {
    ^docker compose -p $stack.Name ...$file_flags up -d --pull always --remove-orphans
    null
  } catch {
    print --stderr $"Error: failed to update ($stack.Name)."
    $stack.Name
  }
}

def refresh-after-update [] {
  print "==> Pruning dangling images..."
  ^docker image prune -f

  print "==> Refreshing Glance container updates..."
  try {
    ^systemctl start glance-updates.service
    ^docker restart glance | ignore
  } catch {|err|
    print --stderr $"Warning: failed to refresh Glance updates: ($err.msg)"
  }
}

def compose-file-flags []: string -> list<string> {
  split row ","
  | str trim
  | where { is-not-empty }
  | each { prepend "-f" }
  | flatten
}
