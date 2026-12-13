#| # Desktop launcher and tools
#|
#| The Nushell launcher carries its
#| runtime tools so it works outside my interactive shell. I stick with `systemd-run`
#| because switching to Niri’s `spawn-sh` didn’t show a clear speedup.
#|
{
  pkgs,
  inputs,
  lib,
  ...
}:

let
  inherit
    (
      (import (inputs.self + "/lib/scripts.nix") {
        inherit pkgs lib;
      })
    )
    mkNuScript
    ;
in
#| essential software
{
  environment.systemPackages = with pkgs; [
    nautilus
    wev
    xdg-utils

    (mkNuScript {
      file = ./launcher.nu;
      runtimeInputs = with pkgs; [
        systemd
        power-profiles-daemon
        niri
        cliphist
        gpu-screen-recorder
        wl-mirror
        hyprlock
        libnotify
        bluetui
        networkmanager
        kitty
        wl-clipboard
        ashell
        skwd-wall.default
      ];
    })
  ];

  userconfig.xdg.userDirs = {
    enable = true;
    createDirectories = true;
    publicShare = null;
    templates = null;
  };
}
