#| # Phone mounts and keyboard tools
#|
#| I use GVfs so Android phones in file-transfer mode appear in Nautilus without
#| manual mounts. That’s desktop plumbing; drive checks stay in the shared
#| disk-health module. Vial is for configuring programmable keyboards.
#|
{
  pkgs,
  inputs,
  lib,
  ...
}:

let
  inherit
    (
      (import (inputs.self + "/lib/scripts.nix") {
        inherit pkgs lib;
      })
    )
    mkNuScript
    ;
in
{
  # Android MTP mounts in Nautilus, including libmtp udev rules and FUSE access.
  services.gvfs.enable = true;

  environment.systemPackages = with pkgs; [
    # keyboard configuration
    vial
  ];
}
