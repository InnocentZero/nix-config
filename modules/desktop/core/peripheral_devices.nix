#| # Phone mounts and keyboard tools
#|
#| I use GVfs so Android phones in file-transfer mode appear in Nautilus without
#| manual mounts. That’s desktop plumbing; drive checks stay in the shared
#| disk-health module. Vial is for configuring programmable keyboards.
#|
{
  pkgs,
  ...
}:
{
  # Android MTP mounts in Nautilus, including libmtp udev rules and FUSE access.
  services.gvfs.enable = true;

  environment.systemPackages = with pkgs; [
    # keyboard configuration
    vial
  ];

  # Load the Hidraw rules for vial
  services.udev.packages = [ pkgs.vial ];
}
