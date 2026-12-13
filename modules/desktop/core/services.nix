#| # Laptop session services
#|
#| Keep NetworkManager, battery status, power profiles, and Bluetooth with the
#| desktop role rather than pulling them into the server.
#|
{ pkgs, lib, ... }:

lib.mkMerge [
  #| networking
  {
    networking.networkmanager.enable = true;
  }

  #| battery
  {
    services.power-profiles-daemon.enable = true;
    services.upower = {
      enable = true;
      noPollBatteries = true;
    };
  }

  #| bluetooth
  {
    hardware.bluetooth.enable = true;
    hardware.bluetooth.powerOnBoot = true;

    environment.systemPackages = with pkgs; [
      bluetui
    ];
  }
]
