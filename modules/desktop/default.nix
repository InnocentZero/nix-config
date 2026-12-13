#| # Desktop role
#|
#| Keep the Wayland session separate from its apps. For app sandboxes start from
#| Flathub permissions, but verify the actual Nixpkgs build: trust stores, paths, and
#| portal integration can differ. Grant each app the sockets, D-Bus names, and
#| files it needs instead of the whole home or session bus.
#| If a wrapper breaks, compare the installed build with the upstream manifest and
#| add only what’s missing.
#|
{
  imports = [
    ./core
    ./apps
  ];
}
