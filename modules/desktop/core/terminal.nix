#| # Kitty terminal
#|
#| I use Kitty with the Nerd Font variant of JetBrains Mono and keep my colors and
#| Alt-based shortcuts together. Shell integration lets me jump to a prompt or copy
#| the last command’s output without selecting it by hand.
#|
{ pkgs, config, ... }:

{
  userconfig.home.sessionVariables.TERMINAL = "kitty";

  userconfig.programs.kitty = {
    enable = true;
    font = {
      name = "JetBrainsMono Nerd Font";
      package = pkgs.nerd-fonts.jetbrains-mono;
      size = 12;
    };

    settings = {
      force_ltr = "no";

      disable_ligatures = "cursor";

      box_drawing_scale = "0.001, 1, 1.5, 2";

      cursor_shape = "beam";
      cursor_beam_thickness = 1.5;
      cursor_underline_thickness = 2.0;
      cursor_blink_interval = -1;
      cursor_stop_blinking_after = 15.0;

      scrollback_lines = 1000;
      scrollback_pager = "less --chop-long-lines --RAW-CONTROL-CHARS +INPUT_LINE_NUMBER";
      scrollback_pager_history_size = 1000;

      url_style = "curly";
      open_url_with = "default";
      url_prefixes = "file ftp ftps gemini git gopher http https irc ircs kitty mailto news sftp ssh";
      detect_urls = "no";

      copy_on_select = "no";
      paste_actions = "quote-urls-at-prompt";
      strip_trailing_spaces = "never";
      select_by_word_characters = "@-./_~?&=%+#";
      click_interval = -1.0;

      focus_follows_mouse = "no";

      pointer_shape_when_grabbed = "arrow";
      default_pointer_shape = "beam";
      pointer_shape_when_dragging = "beam";

      repaint_delay = 10;
      input_delay = 3;
      sync_to_monitor = "yes";

      enable_audio_bell = "no";
      visual_bell_duration = 0;
      window_alert_on_bell = "yes";
      bell_on_tab = " ";
      command_on_bell = "none";
      bell_path = "none";

      remember_window_size = "yes";
      initial_window_width = 960;
      initial_window_height = 540;

      enabled_layouts = "all";
      window_resize_step_cells = 2;
      window_resize_step_lines = 2;

      window_border_width = "0.5pt";
      draw_minimal_borders = "yes";
      window_margin_width = 0;
      single_window_margin_width = -1;
      window_padding_width = 0;
      placement_strategy = "center";

      inactive_text_alpha = 1.0;

      resize_debounce_time = 0.1;
      resize_in_steps = "no";
      visual_window_select_characters = "1234567890ABCDEFGHIJKLMNOPQRSTUVWXYZ";

      confirm_os_window_close = -1;
      hide_window_decorations = "yes";
      window_logo_path = "none";
      window_logo_position = "bottom-right";
      window_logo_alpha = 0.5;

      tab_bar_edge = "top";
      tab_bar_margin_width = 0.0;
      tab_bar_margin_height = "0.0 0.0";
      tab_bar_style = "powerline";
      tab_bar_align = "left";
      tab_bar_min_tabs = 1;
      tab_switch_strategy = "previous";
      tab_fade = "0.25 0.5 0.75 1";
      tab_separator = "┋";
      tab_powerline_style = "slanted";
      tab_activity_symbol = "none";
      active_tab_font_style = "bold";
      inactive_tab_font_style = "normal";

      background_opacity = 1.00;
      dim_opacity = 0.75;

      shell = "nu";
      editor = ".";

      close_on_child_death = "yes";

      allow_remote_control = "no";
      listen_on = "none";

      update_check_interval = 24;

      #| Allow clipboard writes; prompt before a program reads the clipboard.
      clipboard_control = "write-clipboard write-primary read-clipboard-ask read-primary-ask";
      clipboard_max_size = 64;
      allow_hyperlinks = "yes";

      shell_integration = "no-cursor";
      notify_on_cmd_finish = ''unfocused 1.0 command notify-send "job finished with status: %s" %c'';

      allow_cloning = "ask";
      clone_source_strategies = "venv,conda,env_var,path";

      term = "xterm-kitty";

      linux_display_server = "wayland";

      macos_option_as_alt = "no";
      macos_hide_from_tasks = "no";
      macos_quit_when_last_window_closed = "no";
      macos_window_resizable = "yes";
      macos_thicken_font = 0;
      macos_traditional_fullscreen = "no";
      macos_show_window_title_in = "all";
      macos_menubar_title_max_length = 0;
      macos_custom_beam_cursor = "no";
      macos_colorspace = "srgb";
      background = "#1d1d20";
      foreground = "#deddda";

      selection_background = "#303030";
      selection_foreground = "#c0bfbc";

      url_color = "#1a5fb4";

      wayland_titlebar_color = "system";
      macos_titlebar_color = "system";

      cursor = "#deddda";
      cursor_text_color = "#1d1d20";

      active_border_color = "#4f4f4f";
      inactive_border_color = "#282828";
      bell_border_color = "#ed333b";
      visual_bell_color = "none";

      active_tab_background = "#242424";
      active_tab_foreground = "#fcfcfc";
      inactive_tab_background = "#303030";
      inactive_tab_foreground = "#b0afac";

      tab_bar_background = "none";
      tab_bar_margin_color = "none";

      color0 = "#1d1d20";
      color1 = "#ed333b";
      color2 = "#57e389";
      color3 = "#ff7800";
      color4 = "#62a0ea";
      color5 = "#9141ac";
      color6 = "#5bc8af";
      color7 = "#deddda";

      color8 = "#9a9996";
      color9 = "#f66151";
      color10 = "#8ff0a4";
      color11 = "#ffa348";
      color12 = "#99c1f1";
      color13 = "#dc8add";
      color14 = "#93ddc2";
      color15 = "#f6f5f4";

      kitty_mod = "alt";
    };

    mouseBindings = {
      "left click" = "ungrabbed mouse_handle_click selection link prompt";
      "shift+left click" =
        "grabbed,ungrabbed mouse_handle_click selection link prompt";
      "ctrl+shift+left release" = "grabbed,ungrabbed mouse_handle_click link";
      "ctrl+shift+left press" = "grabbed discard_event";
      "middle release" = "ungrabbed paste_from_selection";
      "left press" = "ungrabbed mouse_selection normal";
      "ctrl+alt+left press" = "ungrabbed mouse_selection rectangle";
      "left doublepress" = "ungrabbed mouse_selection word";
      "left triplepress" = "ungrabbed mouse_selection line";
      "ctrl+alt+left triplepress" = "ungrabbed mouse_selection line_from_point";
      "right press" = "ungrabbed mouse_selection extend";
      "shift+middle release" = "ungrabbed,grabbed paste_selection";
      "shift+middle press" = "grabbed discard_event";
      "shift+left press" = "ungrabbed,grabbed mouse_selection normal";
      "ctrl+shift+alt+left press" = "ungrabbed,grabbed mouse_selection rectangle";
      "shift+left doublepress" = "ungrabbed,grabbed mouse_selection word";
      "shift+left triplepress" = "ungrabbed,grabbed mouse_selection line";
      "ctrl+shift+alt+left triplepress" =
        "ungrabbed,grabbed mouse_selection line_from_point";
      "shift+right press" = "ungrabbed,grabbed mouse_selection extend";
      "ctrl+shift+right press" = "ungrabbed mouse_show_command_output";
    };

    keybindings = {
      "kitty_mod+c" = "copy_to_clipboard";
      "kitty_mod+v" = "paste_from_clipboard";
      #| Copy just the last command’s output using shell integration.
      "kitty_mod+s" = "launch --stdin-source=@last_cmd_output --type=clipboard";

      "kitty_mod+up" = "scroll_line_up";
      "kitty_mod+k" = "scroll_line_up";

      "kitty_mod+down" = "scroll_line_down";
      "kitty_mod+j" = "scroll_line_down";

      "kitty_mod+u" = "scroll_page_up";
      "kitty_mod+d" = "scroll_page_down";

      "kitty_mod+z" = "scroll_to_prompt -1";
      "kitty_mod+g" = "show_last_command_output";

      "kitty_mod+enter" = "new_window";
      "kitty_mod+shift+enter" = "launch --cwd=current";

      "kitty_mod+x" = "close_window";
      "kitty_mod+]" = "next_window";
      "kitty_mod+[" = "previous_window";

      "kitty_mod+r" = "start_resizing_window";
      "kitty_mod+n" = "focus_visible_window";

      "kitty_mod+l" = "next_tab";
      "kitty_mod+h" = "previous_tab";

      "kitty_mod+t" = "launch --type=tab";
      "kitty_mod+shift+t" = "launch --type=tab --cwd=current";

      "kitty_mod+w" = "close_tab";
      "kitty_mod+q" = "close_os_window";

      "kitty_mod+." = "move_tab_forward";
      "kitty_mod+," = "move_tab_backward";

      "kitty_mod+i" = "set_tab_title";
      "kitty_mod+y" = "next_layout";

      "kitty_mod+equal" = "change_font_size all +2.0";
      "kitty_mod+minus" = "change_font_size all -2.0";
      "kitty_mod+backspace" = "change_font_size all 0";
    };
  };
}
