#| # Nixpad laptop
#|
#| I use nixpad as my daily laptop for development and notes, with a Wayland
#| desktop and Secure Boot.
#|
#| - [ ] Test whether nixpad can run without setuid binaries.
#|
{ inputs, ... }:

{
  #| Hardware and boot, then the desktop and development modules.
  imports = [
    ./hardware-configuration.nix
    (inputs.self + "/modules/features/boot.nix")
    (inputs.self + "/modules/desktop")
    (inputs.self + "/modules/dev")
    (inputs.self + "/modules/dev/devtools.nix")
    (inputs.self + "/modules/dev/notes.nix")
  ];

  my = {
    user.hashedPassword = "$y$j9T$BLEYmr3CVU/qslQK0fEjO.$5cErAQKBY8/FEflYHQXNTds7DpU50DVlSl3QxPZsOzD";
    #| SSH commit signing and the full Neovim setup are laptop-only.
    vcs.signCommits = true;
    nvim.full = true;
  };

  #| Release of this host's first install: a compatibility baseline for
  #| stateful defaults, not an upgrade counter. Never bump it.
  system.stateVersion = "26.05";
  userconfig.home.stateVersion = "26.05";

  #| ## TODO: Firewall
  #|
  #| - [ ] Review which inbound traffic nixpad needs. Test LAN discovery and NetBird
  #|   before tightening the rules.
  #|
  #| ```nix
  #| networking.firewall.allowedTCPPorts = [ ... ];
  #| networking.firewall.allowedUDPPorts = [ ... ];
  #|  networking.firewall.enable = false;
  #| ```
}
