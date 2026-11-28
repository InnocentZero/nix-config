#| # Desktop role
#|
#| I keep the Wayland session separate from its apps. For app sandboxes I start from
#| Flathub permissions, but verify the actual Nixpkgs build: trust stores, paths, and
#| portal integration can differ. I grant each app the sockets, D-Bus names, and
#| files it needs instead of the whole home or session bus.
#| If a wrapper breaks, I compare the installed build with the upstream manifest and
#| add only what’s missing. With `network = true`, Bubblewrap does not filter the
#| app’s traffic.
#|
{
  imports = [
    ./core
    ./apps
  ];
}
