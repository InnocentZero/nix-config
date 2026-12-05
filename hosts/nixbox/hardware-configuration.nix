#| # Nixbox hardware and disk layout
#|
#| I keep the system, home, and Nix store on one LUKS-encrypted Btrfs volume,
#| with a separate EFI partition. I use disk labels so reinstalling with the
#| same layout doesn't mean updating UUIDs.
#|
#| Firmware can power nixbox back on after an outage, but I still have to enter
#| the LUKS passphrase locally. I use `systemd-boot` without TPM auto-unlock or
#| SSH in the initrd. Before I enable remote unlock, I want a key recovery plan
#| and a way to reach the machine over the network before the disk unlocks.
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

  #| Early initrd drivers for USB, Thunderbolt, SATA, NVMe, HID, and SCSI disks.
  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "thunderbolt"
    "ahci"
    "nvme"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-intel" ];
  boot.extraModulePackages = [ ];

  #| Use zstd compression and skip access-time updates on Btrfs.
  fileSystems."/" = {
    device = "/dev/mapper/encroot";
    fsType = "btrfs";
    options = [
      "compress=zstd"
      "noatime"
    ];
  };

  #| Unlock `rootenc` as `/dev/mapper/encroot` at boot.
  boot.initrd.luks.devices."encroot".device = "/dev/disk/by-label/rootenc";

  fileSystems."/home" = {
    device = "/dev/mapper/encroot";
    fsType = "btrfs";
    options = [
      "subvol=home"
      "compress=zstd"
      "noatime"
    ];
  };

  fileSystems."/nix" = {
    device = "/dev/mapper/encroot";
    fsType = "btrfs";
    options = [
      "subvol=nix"
      "compress=zstd"
      "noatime"
    ];
  };

  #| The EFI partition stays unencrypted so the firmware can read it.
  fileSystems."/boot" = {
    device = "/dev/disk/by-label/EFI";
    fsType = "vfat";
    #| Root-only permissions (`0077` mask) on EFI files and dirs.
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
