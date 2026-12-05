#| # Shared NixOS defaults
#|
#| I keep my account, Home Manager, and the settings both installed hosts need
#| here. Polkit belongs in this layer so I can use `run0` on nixbox over SSH;
#| the graphical permission prompt stays in the desktop modules.
#|
{ config, ... }:

{
  #| Shared account, shell environment, networking, and maintenance modules.
  imports = [
    ./hm.nix
    ./users
    ./nix_settings.nix
    ./diskhealth.nix
    ./xdg_compliance.nix
    ./networking.nix
  ];

  #| Disable root password logins, not the root account.
  users.users.root.hashedPassword = "!";
  #| Account and password changes are managed by NixOS, not `passwd` or `useradd`.
  users.mutableUsers = false;
  boot.tmp.cleanOnBoot = true;
  #| Skip the generated NixOS manual to cut rebuild work; command man pages stay enabled.
  documentation.nixos.enable = false;
  security.polkit.enable = true;
  users.users.${config.my.user.name} = {
    isNormalUser = true;
    #| Copy the shared account settings, including the host’s password hash.
    inherit (config.my.user)
      description
      home
      extraGroups
      hashedPassword
      ;
  };

  time.timeZone = "Asia/Kolkata";
  i18n.defaultLocale = "en_GB.UTF-8";
  #| Keep regional formats in British English even if the default locale changes.
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_GB.UTF-8";
    LC_IDENTIFICATION = "en_GB.UTF-8";
    LC_MEASUREMENT = "en_GB.UTF-8";
    LC_MONETARY = "en_GB.UTF-8";
    LC_NAME = "en_GB.UTF-8";
    LC_NUMERIC = "en_GB.UTF-8";
    LC_PAPER = "en_GB.UTF-8";
    LC_TELEPHONE = "en_GB.UTF-8";
    LC_TIME = "en_GB.UTF-8";
  };

  nixpkgs.config.allowUnfree = true;

  #| `system.stateVersion` and `home.stateVersion` record each host's first
  #| install, so they live in `hosts/<name>/default.nix`, not here.
}
