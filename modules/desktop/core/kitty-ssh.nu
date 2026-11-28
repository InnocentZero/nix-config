const ssh_background = "#162236"

def in_kitty [] {
  ($env.TERM? == "xterm-kitty" or $env.KITTY_WINDOW_ID? != null) and $env.TMUX? == null and (is-terminal --stdout)
}

def --wrapped main [...args: string] {
  if not (in_kitty) {
    ^ssh ...$args
    exit $env.LAST_EXIT_CODE
  }

  # Signal the tab bar separately: a terminal reset can clear the pane tint.
  print --no-newline "\e]1337;SetUserVar=nix_config_ssh=MQ==\e\\"
  let push_colors = "\e]30001\e\\"
  let pop_colors = "\e]30101\e\\"
  print --no-newline $"($push_colors)\e]11;($ssh_background)\e\\"
  let exit_code = try { ^ssh ...$args; $env.LAST_EXIT_CODE } catch {|err| $err.exit_code? | default 1 }
  print --no-newline $pop_colors
  print --no-newline "\e]1337;SetUserVar=nix_config_ssh\e\\"
  exit $exit_code
}
