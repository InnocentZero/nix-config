#| # Home Manager as part of NixOS
#|
#| I treat Home Manager as part of my NixOS config, not something I set up or
#| switch separately. With `userconfig`, I keep each feature’s home settings
#| next to its system settings, without repeating the username or splitting
#| the feature across two module trees.
#|
#| When I added nixbox, I kept the integration in the shared base so both hosts
#| get the same package set and login setup without pulling desktop settings
#| onto the server.
#|
{
  inputs,
  config,
  lib,
  ...
}:

{
  imports = [ inputs.home-manager.nixosModules.home-manager ];
  #| Reuse NixOS’s package set and its overlays; no second nixpkgs evaluation.
  home-manager.useGlobalPkgs = true;
  userconfig = {
    #| Compatibility baseline for existing home state, not an upgrade counter.
    home.stateVersion = "26.05";
    #| Skip generating Home Manager’s option reference; package man pages are unaffected.
    manual.manpages.enable = false;
  };
  #| Load session variables early for both local and SSH logins.
  #| - **L1:** Limit the hook to the primary user.
  #| - **L2:** Source the generated environment into the login shell.
  #| - **L3:** Leave other accounts untouched.
  environment.loginShellInit = lib.mkBefore ''
    if [ "$(id -un)" = "${config.user.name}" ]; then
        . ${config.userconfig.home.sessionVariablesPackage}/etc/profile.d/hm-session-vars.sh
    fi
  '';
}
