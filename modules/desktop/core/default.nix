#| # Core desktop session
#|
#| I split the Wayland session into modules so each one can keep its settings and
#| dependencies together. Apps are assembled separately.
#|
let
  desktopModules = [
    #| Compositor + login
    "compositor"
    #| theming
    "theming"
    #| shell
    "gui_shell"
    #| notifications
    "notifs"
    #| idle daemon and locking
    "idle_daemon"
    #| portals
    "portals"
    #| essential stuff + script packages
    "essentials"
    #| kitty stuff
    "terminal"
    #| polkit + PAM-auth + keyring
    "security"
    #| clipboard config
    "clipboard"
    #| nightlight eye protection
    "nightlight"
    #| pipewire audio
    "audio"
    #| fonts and icon themes
    "fonts"
    #| networkmanager, power profiles, and bluetooth
    "services"
    #| mtp and keyboard configuration
    "peripheral_devices"
    #| ssh background tinting
    "desktop_networking"
  ];
in
{
  imports = map (name: ./. + "/${name}.nix") desktopModules;
}
