#| # Desktop fonts and icons
#|
#| I keep the font packages and Fontconfig defaults together so regular apps and the
#| browser sandboxes that inherit this list see the same glyphs.
#|
{ pkgs, ... }:

{
  fonts.packages = with pkgs; [
    source-code-pro

    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
    noto-fonts-monochrome-emoji
    noto-fonts-lgc-plus

    dejavu_fonts
    fira-code

    nerd-fonts.jetbrains-mono
    nerd-fonts.symbols-only

    font-awesome
  ];

  environment.systemPackages = with pkgs; [
    adwaita-icon-theme
    hicolor-icon-theme
  ];

  fonts.fontconfig.defaultFonts = {
    serif = [ "Noto Serif" ];
    sansSerif = [ "Noto Sans" ];
    monospace = [ "JetBrainsMono Nerd Font" ];
    emoji = [ "Noto Color Emoji" ];
  };
}
