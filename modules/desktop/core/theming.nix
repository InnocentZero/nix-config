#| # Desktop look and feel
#|
#| I keep the cursor and GTK defaults together and set toolkit hints so Qt and
#| Electron can use Wayland where supported.
#|
{ pkgs, config, ... }:
{
  userconfig.home.pointerCursor = {
    enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Ice";
    size = 24;
    dotIcons.enable = false;
  };

  userconfig.home.sessionVariables = {
    QT_WAYLAND_FORCE_DPI = "physical";
    QT_WAYLAND_DISABLE_WINDOWDECORATION = 1;
    _JAVA_AWT_WM_NONREPARENTING = 1;
    QT_QPA_PLATFORM = "wayland";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
    QT_QPA_PLATFORMTHEME = "gtk3";
    QT_QPA_PLATFORMTHEME_QT6 = "gtk3";
  };

  programs.dconf = {
    enable = true;
    profiles.user = {
      enableUserDb = true;
      databases = [
        {
          settings = {
            "org/gnome/desktop/interface" = {
              accent-color = "purple";
              color-scheme = "prefer-dark";
              gtk-theme = "adw-gtk3";
            };
          };
        }
      ];
    };
  };
}
