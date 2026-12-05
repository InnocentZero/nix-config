$env.PROMPT_COMMAND = {|| }
$env.PROMPT_COMMAND_RIGHT = {|| }

$env.PROMPT_INDICATOR = {|| "> " }
$env.PROMPT_INDICATOR_VI_INSERT = {|| ": " }
$env.PROMPT_INDICATOR_VI_NORMAL = {|| "> " }
$env.PROMPT_MULTILINE_INDICATOR = {|| "::: " }

$env.ENV_CONVERSIONS = {
  "PATH": {
    from_string: {|s| $s | split row (char esep) | path expand --no-symlink }
    to_string: {|v| $v | path expand --no-symlink | str join (char esep) }
  }
  "Path": {
    from_string: {|s| $s | split row (char esep) | path expand --no-symlink }
    to_string: {|v| $v | path expand --no-symlink | str join (char esep) }
  }
}

$env.NU_LIB_DIRS = [
  ($nu.default-config-dir | path join 'scripts')
  ($nu.data-dir | path join 'completions')
]

$env.NU_PLUGIN_DIRS = [
  ($nu.default-config-dir | path join 'plugins')
]

$env.NEWT_COLORS = "root=#CAD3F5,#1D1D20
border=#CAD3F5,#1D1D20
window=#CAD3F5,#1D1D20
shadow=#1D1D20,#1D1D20
title=#8AADF4,#1D1D20
button=#A5ADCB,#1D1D20
button_active=#1D1D20,#CAD3F5
actbutton=#8AADF4,#1D1D20
compactbutton=#8AADF4,#1D1D20
checkbox=#CAD3F5,#1D1D20
actcheckbox=#1D1D20,#8AADF4
entry=#CAD3F5,#1D1D20
actentry=#8AADF4,#1D1D20
disentry=#A5ADCB,#1D1D20
textbox=#CAD3F5,#1D1D20
acttextbox=#8AADF4,#1D1D20
label=#CAD3F5,#1D1D20
listbox=#CAD3F5,#1D1D20
actlistbox=#8AADF4,#1D1D20
sellistbox=#494D64,#1D1D20
actsellistbox=#8AADF4,#1D1D20"
