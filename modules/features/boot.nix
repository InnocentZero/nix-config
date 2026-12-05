#| # Laptop boot and recovery
#|
#| I use Lanzaboote for signed UKIs and Plymouth for a quiet startup. Lanzaboote owns
#| the boot entries, and the keys stay in `/var/lib/sbctl`, outside the repo and
#| store. Automatic enrollment isn’t a recovery plan: keep backups and a bootable
#| fallback before changing it.
#| I build Lanzaboote against the final host package set. Importing its flake output
#| evaluates another nixpkgs, and using `prev` for dependencies misses stdenv
#| overrides and the usual Bash/coreutils cache hits.
#|
{
  inputs,
  pkgs,
  lib,
  ...
}:
{
  imports = [ "${inputs.lanzaboote}/nix/modules/lanzaboote.nix" ];

  nixpkgs.overlays = [
    (final: _: {
      inherit
        (import "${inputs.lanzaboote}/nix/packages" {
          #| Share the host’s final stdenv and cacheable dependencies.
          pkgs = final;
          inherit (inputs.lanzaboote.inputs) rust-overlay;
          crane = inputs.lanzaboote.inputs.crane.mkLib final;
        })
        lzbt
        ;
    })
  ];

  environment.systemPackages = [ pkgs.sbctl ];
  boot = {
    loader = {
      #| Avoid two installers managing the boot entries.
      systemd-boot.enable = lib.mkForce false;
      efi.canTouchEfiVariables = true;
    };
    kernelPackages = pkgs.linuxPackages_latest;
    lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
      autoGenerateKeys.enable = true;
      autoEnrollKeys = {
        enable = true;
        autoReboot = true;
      };
    };
    plymouth = {
      enable = true;
      theme = "abstract_ring";
      themePackages = [
        (pkgs.adi1090x-plymouth-themes.override {
          selected_themes = [ "abstract_ring" ];
        })
      ];
    };
    consoleLogLevel = 0;
    kernelParams = [
      "quiet"
      "splash"
      "rd.systemd.show_status=false"
      "systemd.show_status=false"
    ];
  };
}
