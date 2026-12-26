#| # Music
#|
#| Add a launcher entry for the terminal music player. The launcher opens
#| Terminal=true entries in Kitty.
#|
{
  config,
  lib,
  pkgs,
  ...
}:

{
  userconfig.xdg.configFile."ratune/config.toml".source =
    (pkgs.formats.toml { }).generate "ratune-config.toml"
      {
        server = {
          url = "http://navidrome.nixbox.netbird.cloud";
          username = config.my.user.name;
          alias = "Navidrome";
          password_keyring = "secret-service";
        };

        #| Ask Navidrome to convert formats Ratune cannot decode; direct-play everything else.
        player.transcode = {
          opus = "mp3";
          ape = "flac";
        };
      };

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
