#| # Ashell and wallpaper
#|
#| I use Ashell for status, controls, and idle inhibition, but keep Mako for
#| dismissing notifications and showing the lock warning. Ashell’s inhibitor avoids a
#| separate systemd workaround. I set themes per app rather than using Stylix just to
#| align a few colors.
#| I build `skwd-wall` against the host’s package set because its upstream flake output
#| evaluates another nixpkgs.
#|
{
  inputs,
  pkgs,
  lib,
  config,
  ...
}:

let
  skwdRelease = lib.importJSON "${inputs.skwd-wall}/nix/release.json";
in
{
  imports = [
    (
      { pkgs, ... }@args:
      {
        _file = "${inputs.skwd-wall}/nix/nixos.nix";
      }
      // import "${inputs.skwd-wall}/nix/nixos.nix" {
        #| Hand the upstream module the already-overlaid package.
        self.packages.x86_64-linux = pkgs.skwd-wall;
        release = skwdRelease;
      } args
    )
  ];

  nixpkgs.overlays = [
    (final: _: {
      skwd-wall = import "${inputs.skwd-wall}/nix/binary-packages.nix" {
        #| Use the final host stdenv for the upstream wrapper’s dependencies.
        pkgs = final;
        release = skwdRelease;
      };
    })
  ];

  environment.systemPackages = with pkgs; [
    # for, well, network manager applet
    networkmanagerapplet
  ];

  # Top bar
  userconfig.programs.ashell = {
    enable = true;
    systemd = {
      target = "graphical-session.target";
      enable = true;
    };
    settings = {
      outputs = "All";
      layer = "Top";
      language = "en-US";

      appearance = {
        bar = {
          surface = "solid";
          radius = "none";
          padding = 1;
          margin = 2;
        };

        success_color = "#a6e3a1";
        warning_color = "#f9e2af";
        danger_color = "#f38ba8";
        text_color = "#cccccc";

        workspace_colors = [ "#fcfcfc" ];

        primary_color = {
          base = "#fcfcfc";
          text = "#1e1e2e";
        };

        background_color = {
          base = "#1d1d20";
          weak = "#313244";
          strong = "#45475a";
          text = "#cccccc";
        };
      };

      osd = {
        enabled = true;
        timeout = 1500;
        show_volume_percentage = true;
        show_brightness_percentage = true;
      };

      modules = {
        left = [
          "Settings"
          "Workspaces"
        ];
        right = [
          "Privacy"
          "Tray"
          "Tempo"
          "SystemInfo"
        ];
      };

      tempo.clock_format = "%a %d/%m/%Y %R";
      tray.right_click = "Open";

      settings = {
        indicators = [
          "Audio"
          "Microphone"
          "Brightness"
          "IdleInhibitor"
          "Bluetooth"
          "Network"
          "Vpn"
          "Battery"
          "PowerProfile"
        ];
        battery_format = "IconAndPercentageAndTime";
        peripheral_battery_format = "IconAndTime";
        audio_indicator_format = "IconAndPercentage";
        microphone_indicator_format = "IconAndPercentage";
        network_indicator_format = "IconAndPercentage";
        bluetooth_indicator_format = "IconAndValue";
        brightness_indicator_format = "IconAndPercentage";
        peripheral_indicators = "All";
      };
      system_info = {
        indicators = [
          "Cpu"
          "Memory"
          "Temperature"
          "DownloadSpeed"
          "UploadSpeed"
        ];
        interval = 5;
      };
    };
  };
  # Wallpaper
  services.skwd-deck.enable = true;
}
