source catppuccin_macchiato.nu

$env.config.show_banner = false
$env.config.buffer_editor = ""
$env.config.use_ansi_coloring = true
$env.config.edit_mode = "vi"
$env.config.use_kitty_protocol = true

$env.config.ls.clickable_links = false
$env.config.rm.always_trash = true

$env.config.table.trim = {
  methodology: truncating
  truncating_suffix: "..."
}

$env.config.history = {
  sync_on_enter: false
  file_format: "sqlite"
  isolation: true
}

$env.config.cursor_shape = {
  vi_insert: line
  vi_normal: block
}

source cargo-completions.nu

let fish_completer = {|place|
    let profiles = (complete-cargo-profile $place.command)
    if ($profiles | is-not-empty) { return $profiles }

    ^fish --command 'complete --do-complete "$argv[1]"' -- ($place.command | str join ' ')
    | from tsv --flexible --noheaders --no-infer
    | rename value description
    | update value {|row|
      let value = $row.value
      let need_quote = ['\' ',' '[' ']' '(' ')' ' ' '\t' "'" '"' "`"] | any {$in in $value}
      if ($need_quote and ($value | path exists)) {
        let expanded_path = if ($value starts-with '~') {$value | path expand --no-symlink} else {$value}
        $'"($expanded_path | str replace --all "\"" "\\\"")"'
      } else {$value}
    }
}
$env.config.completions.external.completer = $fish_completer

$env.config.hooks = {
  display_output: "if (term size).columns >= 100 { table -e } else { table }"
}

$env.config.keybindings = [
  {
    name: completion_menu
    modifier: none
    keycode: tab
    mode: [vi_normal vi_insert]
    event: {
      until: [
        {send: menu name: completion_menu}
        {send: menunext}
        {edit: complete}
      ]
    }
  }
  {
    name: completion_previous_menu
    modifier: shift
    keycode: backtab
    mode: [vi_normal vi_insert]
    event: {send: menuprevious}
  }
]

$env.config.menus = [
  {
    name: completion_menu
    only_buffer_difference: false
    marker: "| "
    type: {
      layout: columnar
      columns: 4
      col_width: 20
      col_padding: 2
    }
    style: {
      text: cyan
      selected_text: {attr: b}
      description_text: violet
      match_text: {attr: u}
      selected_match_text: {attr: ub}
    }
  }
]

source zoxide.nu

# cat ~/.config/nushell/ginkgo.txt

use starship.nu
$env.PROMPT_INDICATOR_VI_INSERT = ": "
$env.PROMPT_INDICATOR_VI_NORMAL = "> "
$env.PROMPT_MULTILINE_INDICATOR = "::: "
