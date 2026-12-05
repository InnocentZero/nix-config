from weakref import WeakKeyDictionary

SSH_MARKER = "nix_config_ssh"
SSH_COLORS = {
    "active_bg": 0x1E3A5F,
    "active_fg": 0xB6DCFF,
    "inactive_bg": 0x162236,
    "inactive_fg": 0x81AEE2,
}
original_colors = WeakKeyDictionary()


def on_set_user_var(boss, window, data):
    if data["key"] == SSH_MARKER and (tab := window.tabref()) is not None:
        tab.mark_tab_bar_dirty()


def on_tab_bar_dirty(boss, window, data):
    # Derive the highlight from the panes currently in each tab, including
    # when a pane closes or moves or more than one pane is running SSH.
    for tab in data["tab_manager"].tabs:
        if any(pane.user_vars.get(SSH_MARKER) == "1" for pane in tab):
            if tab not in original_colors:
                original_colors[tab] = {name: getattr(tab, name) for name in SSH_COLORS}
                for name, color in SSH_COLORS.items():
                    setattr(tab, name, color)
        elif (colors := original_colors.pop(tab, None)) is not None:
            for name, color in colors.items():
                setattr(tab, name, color)
