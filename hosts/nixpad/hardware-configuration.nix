#| # Nixpad hardware and disk layout
#|
#| I keep `/`, `/home`, and `/nix` on one LUKS-encrypted Btrfs volume,
#| with a separate EFI partition. I use disk labels so I can reinstall with
#| the same layout without updating UUIDs. Disk swap has its own LUKS
#| partition. See the Nixpad section in the README for fresh-install commands.
#|
{
  config,
  lib,
  modulesPath,
  ...
}:

{
  #| Fallback hardware scan module for undetected devices.
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  #| Storage and USB drivers needed before mounting root.
  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "usb_storage"
    "sd_mod"
    "rtsx_pci_sdmmc"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-amd" ];
  boot.extraModulePackages = [ ];

  #| Unlock `rootenc` and `swapenc` as `/dev/mapper/luks-root` and
  #| `/dev/mapper/luks-swap` before mounting filesystems or enabling disk swap.
  boot.initrd.luks.devices."luks-root".device = "/dev/disk/by-label/rootenc";
  boot.initrd.luks.devices."luks-swap".device = "/dev/disk/by-label/swapenc";

  #| Use zstd compression on Btrfs and skip access-time writes.
  fileSystems."/" = {
    device = "/dev/mapper/luks-root";
    fsType = "btrfs";
    options = [
      "compress=zstd"
      "noatime"
    ];
  };

  #| The EFI partition stays unencrypted so the firmware can read it.
  fileSystems."/boot" = {
    device = "/dev/disk/by-label/EFI";
    fsType = "vfat";
    #| Keep EFI files and directories accessible only to root.
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  #| Fall back to encrypted disk swap after the higher-priority zram swap.
  swapDevices = [
    {
      device = "/dev/mapper/luks-swap";
      priority = 10;
    }
  ];

  #| Trade some CPU and RAM for fewer trips to slower encrypted disk swap.
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    priority = 100;
    memoryMax = 8 * 1024 * 1024 * 1024;
    memoryPercent = 33;
  };

  #| Home and the Nix store are subvolumes, not separate partitions.
  fileSystems."/home" = {
    device = "/dev/mapper/luks-root";
    fsType = "btrfs";
    options = [
      "subvol=home"
      "compress=zstd"
      "noatime"
    ];
  };

  fileSystems."/nix" = {
    device = "/dev/mapper/luks-root";
    fsType = "btrfs";
    options = [
      "subvol=nix"
      "compress=zstd"
      "noatime"
    ];
  };

  hardware.graphics.enable = true;
  #| Keep 32-bit graphics support for Steam and older apps.
  hardware.graphics.enable32Bit = true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
