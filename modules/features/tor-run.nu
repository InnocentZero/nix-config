# Run a command routed through a local SOCKS5 proxy (defaults to 127.0.0.1:9150)
def --wrapped main [...args: string] {
  if ($args | is-empty) {
    print "Usage: tor-run <command> [args...]  (override port with TOR_SOCKS_PORT=9050)"
    return
  }

  let port = ($env.TOR_SOCKS_PORT? | default 9150)
  let cfg = (^mktemp -t tor-run.XXXXXX | str trim)
  $"strict_chain\nproxy_dns\n[ProxyList]\nsocks5 127.0.0.1 ($port)\n" | save -f $cfg

  let cmd = ($args | first)
  let cmd_args = ($args | skip 1)
  let exit_code = try {
    ^proxychains4 -q -f $cfg $cmd ...$cmd_args
    0
  } catch { |err|
    $err.exit_code? | default 1
  }

  rm -f $cfg
  exit $exit_code
}
