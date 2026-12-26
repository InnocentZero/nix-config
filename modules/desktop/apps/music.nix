#| # Music
#|
#| Add a launcher entry for the terminal music player. The launcher opens
#| Terminal=true entries in Kitty.
#|
{ lib, pkgs, ... }:

{
  environment.systemPackages = [
    pkgs.ratune
    (pkgs.makeDesktopItem {
      name = "ratune";
      desktopName = "Ratune";
      comment = "Play music from a Subsonic-compatible server";
      exec = lib.getExe pkgs.ratune;
      terminal = true;
      categories = [
        "AudioVideo"
        "Audio"
        "Player"
      ];
    })
  ];
}
