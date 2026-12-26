#| # Desktop applications
#|
{ pkgs, ... }:

let
  appModules = [
    "browsers"
    "comms"
    "general_utils"
    "accounts"
    "passwords"
    "localsend"
    "steam"
    "music"
  ];
in
{
  imports = map (name: ./. + "/${name}.nix") appModules;

  environment.systemPackages = with pkgs; [
    xdg-dbus-proxy
    bubblewrap
  ];
}
