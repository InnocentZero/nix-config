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
  ];
in
{
  imports = map (name: ./. + "/${name}.nix") appModules;

  environment.systemPackages = with pkgs; [
    xdg-dbus-proxy
    bubblewrap
  ];
}
