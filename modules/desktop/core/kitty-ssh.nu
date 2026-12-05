def in_kitty [] {
  ($env.TERM? == "xterm-kitty" or $env.KITTY_WINDOW_ID? != null) and $env.TMUX? == null and (is-terminal --stdout)
}

def --wrapped main [...args: string] {
  if not (in_kitty) {
    ^ssh ...$args
    exit $env.LAST_EXIT_CODE
  }

  print --no-newline "\e]1337;SetUserVar=nix_config_ssh=MQ==\e\\"
  let exit_code = try { ^ssh ...$args; $env.LAST_EXIT_CODE } catch {|err| $err.exit_code? | default 1 }
  print --no-newline "\e]1337;SetUserVar=nix_config_ssh\e\\"
  exit $exit_code
}
