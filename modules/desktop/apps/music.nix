#| # Music
#|
#| Run Ratune, a really cool TUI for subsonic
#|
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  mkNixPak = inputs.nixpak.lib.nixpak { inherit lib pkgs; };
  sandboxedRatune =
    (mkNixPak {
      config =
        { sloth, ... }:
        {
          app.package = pkgs.ratune;
          flatpak.appId = "io.github.acmagn.ratune";

          dbus.policies = {
            "org.freedesktop.secrets" = "talk";
            "org.freedesktop.Notifications" = "talk";
            "org.mpris.MediaPlayer2.ratune.*" = "own";
          };

          etc.sslCertificates.enable = true;

          bubblewrap = {
            network = true;
            #| Keep the terminal available for the TUI and fzf
            sharePgid = true;
            dieWithParent = false;
            sockets.pipewire = true;

            bind.rw = map (dir: sloth.mkdir (sloth.concat' dir "/ratune")) [
              sloth.xdgConfigHome
              sloth.xdgCacheHome
              sloth.xdgStateHome
              sloth.runtimeDir
            ];

            #| CPAL uses ALSA on Linux; this routes ALSA through PipeWire
            bind.ro =
              map
                (name: [
                  (toString config.environment.etc."alsa/conf.d/${name}".source)
                  "/etc/alsa/conf.d/${name}"
                ])
                [
                  "49-pipewire-modules.conf"
                  "50-pipewire.conf"
                  "99-pipewire-default.conf"
                ];
            tmpfs = [ "/tmp" ];
          };
        };
    }).config.env;
in
{
  #| Start playback infrastructure at graphical login, without opening the TUI
  userconfig.systemd.user.services.ratune = {
    Unit = {
      Description = "Sandboxed Ratune playback daemon";
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Type = "exec";
      Environment = [ "DBUS_SESSION_BUS_ADDRESS=unix:path=%t/bus" ];
      ExecStart = "${lib.getExe' sandboxedRatune "ratune"} daemon";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  userconfig.programs.ratune = {
    enable = true;
    #| The app and daemon both use the system-installed NixPak wrapper.
    package = null;
    settings = {
      server = {
        url = "http://navidrome.nixbox.netbird.cloud";
        username = config.my.user.name;
        alias = "Navidrome";
        password_keyring = "secret-service";
      };

      #| Keep queue columns aligned even when a song has no track number
      ui.nptab.queue.queue_template = "{n:<5}{title:<40}  {artist:<25}  {duration:>5}";

      #| Ask Navidrome to convert formats Ratune cannot decode; direct-play everything else
      player.transcode = {
        opus = "mp3";
        ape = "flac";
      };
    };
  };

  environment.systemPackages = [ sandboxedRatune ];
}
