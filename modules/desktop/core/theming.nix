#| # Desktop look and feel
#|
#| Keep the cursor and GTK defaults together and set toolkit hints so Qt and
#| Electron can use Wayland where supported.
#|
{ pkgs, ... }:
let
  qtctConfig = ''
    [Appearance]
    style=Fusion
    custom_palette=true
    color_scheme_path=${./qt-soteria.conf}
    icon_theme=Adwaita

    [Interface]
    stylesheets=${./qt-dialogs.qss}
  '';
in
{
  #| Use cached Qt plugins and data files instead of rebuilding individual apps.
  qt = {
    enable = true;
    platformTheme = "qt5ct";
  };

  userconfig.xdg.configFile = {
    "qt5ct/qt5ct.conf".text = qtctConfig;
    "qt6ct/qt6ct.conf".text = qtctConfig;
  };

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
    QT_QPA_PLATFORM = "wayland;xcb";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";

    #| Newt color palette for nmtui
    NEWT_COLORS = ''
      root=#CAD3F5,#1D1D20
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
      actsellistbox=#8AADF4,#1D1D20
    '';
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
            };
          };
        }
      ];
    };
  };
}
