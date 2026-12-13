#| # Minimal live installer for local or headless reinstalls
#|
#| I use this image to boot from USB and finish the install over SSH at
#| `nixos-installer.local`. It starts from the minimal text-mode ISO, uses my public
#| key, and doesn’t need an installed host’s hardware config or NetBird enrollment.
#| From the repo root on x86_64 Linux, run `nix build .#iso`; find the image at
#| `result/iso/*.iso`.
#|
{
  inputs,
  lib,
  modulesPath,
  pkgs,
  ...
}:

let
  #| keys data used with nixos and root users
  keys = import (inputs.self + "/modules/base/users/keys.nix");
in
{
  imports = [
    (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix")
  ];

  networking.hostName = "nixos-installer";

  #| Advertise nixos-installer.local via mDNS so headless installs work without
  #| plugging in a monitor just to read the DHCP IP
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
    settings.publish = {
      disable-publishing = false;
      publish-addresses = true;
    };
  };

  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      #| Allow root SSH with a key, not a password.
      PermitRootLogin = "prohibit-password";
    };
  };

  users.users = {
    nixos.openssh.authorizedKeys.keys = [ keys.login ];
    root.openssh.authorizedKeys.keys = [ keys.login ];
  };

  boot.loader.timeout = lib.mkForce 3;

  isoImage = {
    #| Avoid graphical GRUB framebuffer freezes on picky UEFI firmwares (e.g. NUC).
    forceTextMode = true;
    grubTheme = null;
    squashfsCompression = "zstd -Xcompression-level 6";
  };

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  #| Bunch of useful first-boot + recovery tools
  environment.systemPackages = with pkgs; [
    btrfs-progs
    cryptsetup
    dosfstools
    git
    jujutsu
    neovim
    nushell
    parted
    rsync
    sbctl
  ];
}
