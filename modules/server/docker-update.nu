def main [
  ...targets: string # Optional Compose stack names to update (defaults to all running stacks)
] {
  if (^id -u | str trim) != "0" {
    let code = try {
      ^/run/wrappers/bin/sudo docker-update ...$targets
      0
    } catch { |err|
      $err.exit_code? | default 1
    }
    exit $code
  }

  let running = (^docker compose ls --format json | from json)
  let stacks = if ($targets | is-empty) {
    $running
  } else {
    let running_names = ($running | get Name)
    let missing = ($targets | where $it not-in $running_names)
    for name in $missing {
      print --stderr $"Warning: running Compose stack '($name)' not found."
    }
    $running | where Name in $targets
  }

  if ($stacks | is-empty) {
    print "No matching running Compose stacks found."
    return
  }

  let failed = (
    $stacks
    | each { |stack|
      print $"==> Updating ($stack.Name)..."
      let file_flags = (
        $stack.ConfigFiles
        | split row ","
        | where ($it | str trim | is-not-empty)
        | each { |f| ["-f", $f] }
        | flatten
      )
      try {
        ^docker compose -p $stack.Name ...$file_flags up -d --pull always --remove-orphans
        null
      } catch {
        print --stderr $"Error: failed to update ($stack.Name)."
        $stack.Name
      }
    }
    | compact
  )

  print "==> Pruning dangling images..."
  ^docker image prune -f

  print "==> Refreshing Glance container updates..."
  try {
    ^systemctl start glance-updates.service
    ^docker restart glance | ignore
  } catch { |err|
    print --stderr $"Warning: failed to refresh Glance updates: ($err.msg)"
  }

  if ($failed | is-not-empty) {
    print --stderr $"Failed stacks: ($failed | str join ', ')"
    exit 1
  }
}
