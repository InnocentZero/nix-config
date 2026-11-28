source catppuccin_macchiato.nu

$env.config.show_banner = false
$env.config.error_style = "fancy"
$env.config.filesize.unit = "metric"
$env.config.footer_mode = 25
$env.config.float_precision = 2
$env.config.buffer_editor = ""
$env.config.use_ansi_coloring = true
$env.config.bracketed_paste = true
$env.config.edit_mode = "vi"
$env.config.use_kitty_protocol = true
$env.config.recursion_limit = 50

$env.config.ls = {use_ls_colors: true clickable_links: false}
$env.config.rm = {always_trash: true}

$env.config.table = {
  mode: rounded
  index_mode: always
  show_empty: true
  padding: {left: 1 right: 1}
  trim: {
    methodology: truncating
    truncating_suffix: "..."
  }
  header_on_separator: false
}

$env.config.history = {
  max_size: 100_000
  sync_on_enter: false
  file_format: "sqlite"
  isolation: true
}

$env.config.cursor_shape = {
  vi_insert: line
  vi_normal: block
}

$env.config.shell_integration = {
  osc2: true
  osc7: true
  osc8: true
  osc9_9: false
  osc133: true
  osc633: true
  reset_application_mode: true
}

$env.config.plugin_gc = {
  default: {
    enabled: true
    stop_after: 10sec
  }
}

$env.config.completions = {
  case_sensitive: false
  quick: true
  partial: true
  algorithm: "prefix"
  external: {
    enable: true
    max_results: 100
    completer: null
  }
  use_ls_colors: true
}

let fish_completer = {|place|
    fish --command $"complete '--do-complete=($place.command | str replace --all "'" "\\'" | str join ' ')'"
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
    mode: [emacs vi_normal vi_insert]
    event: {
      until: [
        {send: menu name: completion_menu}
        {send: menunext}
        {edit: complete}
      ]
    }
  }
  {
    name: ide_completion_menu
    modifier: control
    keycode: char_n
    mode: [emacs vi_normal vi_insert]
    event: {
      until: [
        {send: menu name: ide_completion_menu}
        {send: menunext}
        {edit: complete}
      ]
    }
  }
  {
    name: history_menu
    modifier: control
    keycode: char_r
    mode: [emacs vi_insert vi_normal]
    event: {send: menu name: history_menu}
  }
  {
    name: help_menu
    modifier: none
    keycode: f1
    mode: [emacs vi_insert vi_normal]
    event: {send: menu name: help_menu}
  }
  {
    name: completion_previous_menu
    modifier: shift
    keycode: backtab
    mode: [emacs vi_normal vi_insert]
    event: {send: menuprevious}
  }
  {
    name: next_page_menu
    modifier: control
    keycode: char_x
    mode: emacs
    event: {send: menupagenext}
  }
  {
    name: undo_or_previous_page_menu
    modifier: control
    keycode: char_z
    mode: emacs
    event: {
      until: [
        {send: menupageprevious}
        {edit: undo}
      ]
    }
  }
  {
    name: escape
    modifier: none
    keycode: escape
    mode: [emacs vi_normal vi_insert]
    event: {send: esc} # NOTE: does not appear to work
  }
  {
    name: cancel_command
    modifier: control
    keycode: char_c
    mode: [emacs vi_normal vi_insert]
    event: {send: ctrlc}
  }
  {
    name: quit_shell
    modifier: control
    keycode: char_d
    mode: [emacs vi_normal vi_insert]
    event: {send: ctrld}
  }
  {
    name: clear_screen
    modifier: control
    keycode: char_l
    mode: [emacs vi_normal vi_insert]
    event: [
      {
        send: clearscreen
      }
    ]
  }
  {
    name: search_history
    modifier: control
    keycode: char_q
    mode: [emacs vi_normal vi_insert]
    event: {send: searchhistory}
  }
  {
    name: open_command_editor
    modifier: control
    keycode: char_o
    mode: [emacs vi_normal vi_insert]
    event: {send: openeditor}
  }
  {
    name: move_up
    modifier: none
    keycode: up
    mode: [emacs vi_normal vi_insert]
    event: {
      until: [
        {send: menuup}
        {send: up}
      ]
    }
  }
  {
    name: move_down
    modifier: none
    keycode: down
    mode: [emacs vi_normal vi_insert]
    event: {
      until: [
        {send: menudown}
        {send: down}
      ]
    }
  }
  {
    name: move_left
    modifier: none
    keycode: left
    mode: [emacs vi_normal vi_insert]
    event: {
      until: [
        {send: menuleft}
        {send: left}
      ]
    }
  }
  {
    name: move_right_or_take_history_hint
    modifier: none
    keycode: right
    mode: [emacs vi_normal vi_insert]
    event: {
      until: [
        {send: historyhintcomplete}
        {send: menuright}
        {send: right}
      ]
    }
  }
  {
    name: move_one_word_left
    modifier: control
    keycode: left
    mode: [emacs vi_normal vi_insert]
    event: {edit: movewordleft}
  }
  {
    name: move_one_word_right_or_take_history_hint
    modifier: control
    keycode: right
    mode: [emacs vi_normal vi_insert]
    event: {
      until: [
        {send: historyhintwordcomplete}
        {edit: movewordright}
      ]
    }
  }
  {
    name: move_to_line_start
    modifier: none
    keycode: home
    mode: [emacs vi_normal vi_insert]
    event: {edit: movetolinestart}
  }
  {
    name: move_to_line_start_2
    modifier: control
    keycode: char_a
    mode: [emacs vi_normal vi_insert]
    event: {edit: movetolinestart}
  }
  {
    name: move_to_line_end_or_take_history_hint
    modifier: none
    keycode: end
    mode: [emacs vi_normal vi_insert]
    event: {
      until: [
        {send: historyhintcomplete}
        {edit: movetolineend}
      ]
    }
  }
  {
    name: move_to_line_end_or_take_history_hint_2
    modifier: control
    keycode: char_e
    mode: [emacs vi_normal vi_insert]
    event: {
      until: [
        {send: historyhintcomplete}
        {edit: movetolineend}
      ]
    }
  }
  {
    name: move_to_line_start_3
    modifier: control
    keycode: home
    mode: [emacs vi_normal vi_insert]
    event: {edit: movetolinestart}
  }
  {
    name: move_to_line_end
    modifier: control
    keycode: end
    mode: [emacs vi_normal vi_insert]
    event: {edit: movetolineend}
  }
  {
    name: move_up_2
    modifier: control
    keycode: char_p
    mode: [emacs vi_normal vi_insert]
    event: {
      until: [
        {send: menuup}
        {send: up}
      ]
    }
  }
  {
    name: move_down_2
    modifier: control
    keycode: char_t
    mode: [emacs vi_normal vi_insert]
    event: {
      until: [
        {send: menudown}
        {send: down}
      ]
    }
  }
  {
    name: delete_one_character_backward
    modifier: none
    keycode: backspace
    mode: [emacs vi_insert]
    event: {edit: backspace}
  }
  {
    name: delete_one_word_backward
    modifier: control
    keycode: backspace
    mode: [emacs vi_insert]
    event: {edit: backspaceword}
  }
  {
    name: delete_one_character_forward
    modifier: none
    keycode: delete
    mode: [emacs vi_insert]
    event: {edit: delete}
  }
  {
    name: delete_one_character_forward_2
    modifier: control
    keycode: delete
    mode: [emacs vi_insert]
    event: {edit: delete}
  }
  {
    name: delete_one_character_backward_2
    modifier: control
    keycode: char_h
    mode: [emacs vi_insert]
    event: {edit: backspace}
  }
  {
    name: delete_one_word_backward_2
    modifier: control
    keycode: char_w
    mode: [emacs vi_insert]
    event: {edit: backspaceword}
  }
  {
    name: move_left_2
    modifier: none
    keycode: backspace
    mode: vi_normal
    event: {edit: moveleft}
  }
  {
    name: newline_or_run_command
    modifier: none
    keycode: enter
    mode: emacs
    event: {send: enter}
  }
  {
    name: move_left_3
    modifier: control
    keycode: char_b
    mode: emacs
    event: {
      until: [
        {send: menuleft}
        {send: left}
      ]
    }
  }
  {
    name: move_right_or_take_history_hint_2
    modifier: control
    keycode: char_f
    mode: emacs
    event: {
      until: [
        {send: historyhintcomplete}
        {send: menuright}
        {send: right}
      ]
    }
  }
  {
    name: redo_change
    modifier: control
    keycode: char_g
    mode: emacs
    event: {edit: redo}
  }
  {
    name: undo_change
    modifier: control
    keycode: char_z
    mode: emacs
    event: {edit: undo}
  }
  {
    name: paste_before
    modifier: control
    keycode: char_y
    mode: emacs
    event: {edit: pastecutbufferbefore}
  }
  {
    name: cut_word_left
    modifier: control
    keycode: char_w
    mode: emacs
    event: {edit: cutwordleft}
  }
  {
    name: cut_line_to_end
    modifier: control
    keycode: char_k
    mode: emacs
    event: {edit: cuttoend}
  }
  {
    name: cut_line_from_start
    modifier: control
    keycode: char_u
    mode: emacs
    event: {edit: cutfromstart}
  }
  {
    name: swap_graphemes
    modifier: control
    keycode: char_t
    mode: emacs
    event: {edit: swapgraphemes}
  }
  {
    name: move_one_word_left_2
    modifier: alt
    keycode: left
    mode: emacs
    event: {edit: movewordleft}
  }
  {
    name: move_one_word_right_or_take_history_hint_2
    modifier: alt
    keycode: right
    mode: emacs
    event: {
      until: [
        {send: historyhintwordcomplete}
        {edit: movewordright}
      ]
    }
  }
  {
    name: move_one_word_left_3
    modifier: alt
    keycode: char_b
    mode: emacs
    event: {edit: movewordleft}
  }
  {
    name: move_one_word_right_or_take_history_hint_3
    modifier: alt
    keycode: char_f
    mode: emacs
    event: {
      until: [
        {send: historyhintwordcomplete}
        {edit: movewordright}
      ]
    }
  }
  {
    name: delete_one_word_forward
    modifier: alt
    keycode: delete
    mode: emacs
    event: {edit: deleteword}
  }
  {
    name: delete_one_word_backward_3
    modifier: alt
    keycode: backspace
    mode: emacs
    event: {edit: backspaceword}
  }
  {
    name: delete_one_word_backward_4
    modifier: alt
    keycode: char_m
    mode: emacs
    event: {edit: backspaceword}
  }
  {
    name: cut_word_to_right
    modifier: alt
    keycode: char_d
    mode: emacs
    event: {edit: cutwordright}
  }
  {
    name: upper_case_word
    modifier: alt
    keycode: char_u
    mode: emacs
    event: {edit: uppercaseword}
  }
  {
    name: lower_case_word
    modifier: alt
    keycode: char_l
    mode: emacs
    event: {edit: lowercaseword}
  }
  {
    name: capitalize_char
    modifier: alt
    keycode: char_c
    mode: emacs
    event: {edit: capitalizechar}
  }
  # The following bindings with `*system` events require that Nushell has
  # been compiled with the `system-clipboard` feature.
  # This should be the case for Windows, macOS, and most Linux distributions
  # Not available for example on Android (termux)
  # If you want to use the system clipboard for visual selection or to
  # paste directly, uncomment the respective lines and replace the version
  # using the internal clipboard.
  {
    name: copy_selection
    modifier: control_shift
    keycode: char_c
    mode: emacs
    event: {edit: copyselection}
    # event: { edit: copyselectionsystem }
  }
  {
    name: cut_selection
    modifier: control_shift
    keycode: char_x
    mode: emacs
    event: {edit: cutselection}
  }
  {
    name: select_all
    modifier: control_shift
    keycode: char_a
    mode: emacs
    event: {edit: selectall}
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
  {
    name: ide_completion_menu
    only_buffer_difference: false
    marker: "| "
    type: {
      layout: ide
      min_completion_width: 0
      max_completion_width: 50
      max_completion_height: 10
      padding: 0
      border: true
      cursor_offset: 0
      description_mode: "prefer_right"
      min_description_width: 0
      max_description_width: 50
      max_description_height: 10
      description_offset: 1
      correct_cursor_pos: false
    }
    style: {
      text: cyan
      selected_text: {attr: b}
      description_text: violet
      match_text: {attr: u}
      selected_match_text: {attr: ub}
    }
  }
  {
    name: history_menu
    only_buffer_difference: true
    marker: "? "
    type: {
      layout: list
      page_size: 10
    }
    style: {
      text: cyan
      selected_text: {attr: b}
      description_text: violet
    }
  }
  {
    name: help_menu
    only_buffer_difference: true
    marker: "? "
    type: {
      layout: description
      columns: 4
      col_width: 20
      col_padding: 2
      selection_rows: 4
      description_rows: 10
    }
    style: {
      text: cyan
      selected_text: {attr: b}
      description_text: violet
    }
  }
]

def gl [] {
  git log --pretty=%h»¦«%s»¦«%aN»¦«%aE»¦«%aD -n 5 | lines
  | split column "»¦«" commit subject name email date
  | upsert date {|d| $d.date | into datetime }
}

source zoxide.nu
source typst-completions.nu
source cargo-completions.nu
source bat-completions.nu
source rg-completions.nu

# cat ~/.config/nushell/ginkgo.txt

use starship.nu
