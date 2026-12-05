#| # Headless server
#|
#| nixbox is my headless NixOS home server for media and self-hosted services.
#|
#| ## Forward apps from a headless server without running a compositor
#|
#| Waypipe lets me run graphical apps on nixbox and display them on my laptop,
#| without running a desktop on the server.
#|
#| Flake inputs and host package set; ignore extra module args.
{ inputs, pkgs, ... }:

{
  #| Server hardware and role modules.
  imports = [
    #| Server disk layout and initrd drivers.
    ./hardware-configuration.nix
    #| Headless server stack (NetBird, Caddy, Compose services).
    (inputs.self + "/modules/server")
    #| Shared dev CLI baseline (without the laptop's full IDE setup).
    (inputs.self + "/modules/dev")
    #| Media workflow tools next to the server's files.
    (inputs.self + "/modules/features/media_tools.nix")
    #| X11 compatibility for forwarded legacy apps.
    (inputs.self + "/modules/features/xwayland.nix")
  ];

  #| GPU access is needed for hardware acceleration.
  hardware.graphics.enable = true;

  #| Server-specific overrides on the shared user account.
  my.user = {
    #| Declarative password hash for `nixbox`.
    hashedPassword = "$y$j9T$fFdweF4XvQioUChMmHBzC0$KH0NRELsotS5qmZQs0c5vuL6XoehRyQuh6dsfobQzB4";
    #| Extra GPU groups appended to the shared defaults.
    extraGroups = [
      #| DRM render-node access.
      "render"
      #| Video device access.
      "video"
    ];
  };

  #| Minimal X11 client for smoke-testing forwarded Xwayland.
  environment.systemPackages = [ pkgs.xeyes ];

  #| Release of this host's first install: a compatibility baseline for
  #| stateful defaults, not an upgrade counter. Never bump it.
  system.stateVersion = "26.05";
  userconfig.home.stateVersion = "26.05";
}
