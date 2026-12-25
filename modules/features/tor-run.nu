# Run a command through a local SOCKS5 proxy using ProxyChains.
#
# The proxy must already be listening on 127.0.0.1.
# Put -- before the command
@example "Run a command using the default proxy" { tor-run -- curl https://example.com }
@example "Use a proxy listening on port 9050" { tor-run --port 9050 -- curl https://example.com }
def main [
  --port: int = 9150 # Local SOCKS5 port
  ...command: string # Command and arguments after the separator
] {
  if ($command | is-empty) {
    return (help main)
  }
  if $port < 1 or $port > 65535 {
    error make {msg: "SOCKS port must be between 1 and 65535"}
  }
  let cfg = mktemp --tmpdir tor-run.XXXXXX
  $"strict_chain\nproxy_dns\n[ProxyList]\nsocks5 127.0.0.1 ($port)\n" | save -f $cfg

  let exit_code = try {
    ^proxychains4 -q -f $cfg ...$command
    0
  } catch {|err|
    $err.exit_code? | default 1
  }

  rm -f $cfg
  exit $exit_code
}
