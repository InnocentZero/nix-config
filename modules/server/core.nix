#| # Headless server basics
#|
#| I keep SSH and HTTP on NetBird, not the ordinary LAN. That lets me verify private
#| SSH and DNS before starting the app stack. SSH requires a key and disallows root;
#| wildcard names are enrolled separately and don’t grant access on their own.
#| I disable sleep to keep nixbox reachable while it’s running. Compose and Glance
#| use system services, so I don’t need user lingering; `run0` needs Polkit, not a
#| persistent user session.
#|
{ config, lib, ... }:

{
  networking = {
    useDHCP = lib.mkDefault true;
    firewall = {
      enable = true;
      #| Allow server ports on NetBird without opening them on the ordinary LAN.
      interfaces.wt0 = {
        allowedTCPPorts = [
          22
          80
        ];
      };
    };
  };

  # UEFI default; override this for a BIOS installation in the hardware module.
  boot.loader.systemd-boot.enable = lib.mkDefault true;
  boot.loader.efi.canTouchEfiVariables = lib.mkDefault true;

  systemd.targets = {
    sleep.enable = false;
    suspend.enable = false;
    hibernate.enable = false;
    hybrid-sleep.enable = false;
    suspend-then-hibernate.enable = false;
  };

  services = {
    netbird = {
      ui.enable = false;
      clients.default.openFirewall = false;
    };
    openssh = {
      enable = true;
      #| Use the interface-specific SSH rule above.
      openFirewall = false;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
      };
    };
  };

  users.users.${config.my.user.name} = {
    openssh.authorizedKeys.keys = [ config.my.user.sshPubkey ];
  };
}
