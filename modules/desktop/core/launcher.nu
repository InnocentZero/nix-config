const options = [
  "app"
  "power"
  "perf"
  "wallpaper"
  "workspace"
  "clipboard"
  "emoji"
  "network"
  "bluetooth"
  "inhibit"
  "record"
  "screenshot"
  "mirror"
]

def main [] {
  let main_menu = $options | input list --fuzzy --no-footer "Choose action: "
  match $main_menu {
    "app" => { apps }
    "power" => { power_menu }
    "perf" => { ppd }
    "wallpaper" => { wallpaper }
    "workspace" => { workspaces }
    "clipboard" => { clipboard }
    "emoji" => { kitten unicode_input | wl-copy }
    "network" => { network }
    "bluetooth" => { bluetui }
    "inhibit" => { inhibit }
    "record" => { recording }
    "screenshot" => { screenshot }
    "mirror" => { mirror }
  }
}

# application
def apps [] {
  let paths = [
    "/run/current-system/sw/share/applications/"
    ($env.XDG_STATE_HOME | path join "nix" "profile" "share" "applications")
    ($env.XDG_DATA_HOME | path join "applications")
  ]

  let entries = $paths
    | where {|path| $path | path exists }
    | each {|path| ls $path | where name =~ ".desktop$" }
    | flatten
    | get name
    | each {|entry| open $entry }
    | uniq-by Name
    | where {|entry| $entry.Name != "Portal" }

  let selected = $entries | input list --fuzzy --no-footer --display Name "Choose application: "
  if ($selected | is-not-empty) {

    if $selected.Terminal {
      systemd-run --user --no-block kitty ...$selected.Exec
    } else {
      systemd-run --user --no-block ...$selected.Exec
    }
  }
}

# power profiles daemon
const power_options = [
  "power off"
  "reboot"
  "log out"
  "hibernate"
  "lock"
  "suspend"
]
def power_menu [] {
  let menu = $power_options | input list --fuzzy --no-footer
  match $menu {
    "power off" => { systemctl poweroff }
    "reboot" => { systemctl reboot }
    "log out" => { niri msg action quit -s }
    "hibernate" => { systemctl hibernate }
    "lock" => { hyprlock }
    "suspend" => { systemctl suspend }
  }
}

# power profiles daemon
const ppd_options = ["power-saver" "balanced"]

def ppd [] {
  let current = powerprofilesctl get

  let new = $ppd_options
    | input list --fuzzy --no-footer --display {|it|
      if ($it == $current) {
        $"> ($it)"
      } else {
        $"  ($it)"
      }
    } "Select profile: "

  if ($new | is-not-empty) {
    powerprofilesctl set $new
  }
}

# wallpaper picker, toggled through the skwd-walld daemon
def wallpaper [] {
  let is_shown = try {
    skwd-helm ui state | from json | get shown
  } catch {
    false
  }

  if $is_shown {
    skwd-helm ui hide
  } else {
    systemd-run --user --no-block skwd-wall-v2
  }
}

# Workspaces
const actions = ["rename" "move" "focus"]
def workspaces [] {
  let action = $actions | input list --no-footer --fuzzy "Choose action: "
  match $action {
    "rename" => { rename_space }
    "move" => { move_to_space }
    "focus" => { focus_space }
  }
}

def rename_space [] {
  let current_name = niri msg --json workspaces
    | from json
    | where is_active == true
    | get name.0

  let new_name = input $"New workspace name [currently ($current_name)]: "

  if ($new_name | is-not-empty) {
    niri msg action set-workspace-name $new_name
  } else {
    niri msg action unset-workspace-name
  }
}

def move_to_space [] {
  let choice = list_workspaces
    | input list --no-footer --fuzzy "Which workspace to move to?"

  if ($choice | is-not-empty) {
    niri msg action move-window-to-workspace $choice
  }
}

def focus_space [] {
  let choice = list_workspaces
    | input list --no-footer --fuzzy "Which workspace to jump to?"

  if ($choice | is-not-empty) {
    niri msg action focus-workspace $choice
  }
}

def list_workspaces []: nothing -> list<string> {
  niri msg --json workspaces
  | from json
  | upsert name {|row| default { $row.idx } }
  | get name
  | sort
}

# clipboard
def clipboard [] {
  let selected = cliphist list
    | lines
    | parse --regex "(?<num>\\d+)\\t(?<contents>.*)"
    | input list --fuzzy --no-footer --display contents

  if ($selected | is-not-empty) {
    $selected | get num | cliphist decode | wl-copy
  }
}

# network
const network_opts = ["saved networks" "more options"]
def network [] {
  let action = $network_opts | input list --no-footer --fuzzy
  match $action {
    "saved networks" => { saved_networks }
    "more options" => { nmtui }
  }
}

def saved_networks [] {
  let selected = nmcli -f NAME,TYPE connection show
    | from ssv --aligned-columns
    | where TYPE == "wifi"
    | get NAME
    | input list --fuzzy --no-footer

  if ($selected | is-not-empty) {
    nmcli device wifi connect $selected
  }
}

# inhibit
def inhibit [] {
  ashell msg toggle-idle-inhibitor
}

# recording
def recording [] {
  let is_recording = ps | where name =~ "gpu-screen" | is-not-empty
  if $is_recording {
    systemctl stop --user recorder.service
  } else {
    let timestamp = (date now | format date `%Y_%m_%d_%H_%M_%S`)
    let screencast_path = $"($env.HOME)/Videos/recording_($timestamp).mp4"

    notify-send "Starting recording"

    (
      systemd-run --user --unit=recorder --no-block
      gpu-screen-recorder
      -w portal
      -restore-portal-session yes
      -a `default_input|default_output`
      -o $screencast_path
    )
  }
}

# screenshot
const screenshot_opts = ["interactive" "window" "screen"]
def screenshot [] {
  let selected = $screenshot_opts | input list --fuzzy --no-footer

  match $selected {
    "interactive" => {
      (
        systemd-run --user --unit="nulaunch_screenshot" --no-block
        niri msg action screenshot
      )
    }
    "screen" => {

      (
        systemd-run --user --unit="nulaunch_screenshot" --no-block
        niri msg action screenshot-screen
      )
    }
    "window" => {
      (
        systemd-run --user --unit="nulaunch_screenshot" --no-block
        niri msg action screenshot-window
      )
    }
  }
}

# mirror
const mirror_fifo = "/tmp/wl-mirror-fifo"
def mirror [] {
  let is_mirroring = ps | where name =~ "wl-mirror" | is-not-empty
  if $is_mirroring {
    handle_mirroring
  } else {
    start_mirroring
  }
}

const handle_mirroring_opts = ["freeze" "unfreeze" "stop"]
def handle_mirroring [] {
  let selected = $handle_mirroring_opts | input list --fuzzy --no-footer
  match $selected {
    "freeze" => { "--freeze\n" out> $mirror_fifo }
    "unfreeze" => { "--unfreeze\n" out> $mirror_fifo }
    "stop" => {
      systemctl stop --user mirror.service
      rm -f $mirror_fifo
    }
  }
}

def start_mirroring [] {
  let outputs = niri msg --json outputs | from json | items {|key _| $key }
  let selected = $outputs | input list --fuzzy --no-footer | default "eDP-1"

  rm -f $mirror_fifo
  mkfifo $mirror_fifo
  (
    systemd-run --user --unit=mirror --no-block
    /bin/sh
    -c
    'exec 3<>"$1"; exec wl-mirror -S "$2" < "$1"'
    sh
    $mirror_fifo
    $selected
  )
}

# helper for desktop parsing
def "from desktop" [] {
  lines
  | skip
  | split column -n 2 "="
  | transpose -dir
  | update Exec {|entry| $entry.Exec | str replace --all --regex '\s+--file-forwarding\b' '' }
  | update Exec {|entry| $entry.Exec | str replace --all --regex '\s+@@[a-zA-Z]?\s+%[fFuU]\s+@@' '' }
  | update Exec {|entry| $entry.Exec | str replace --all --regex '\s+%[fFuU]' '' }
  | update Exec {|entry| $"[($entry.Exec)]" | from nuon }
  | upsert Terminal {|entry| ($entry.Terminal? | default "false") == "true" }
}
