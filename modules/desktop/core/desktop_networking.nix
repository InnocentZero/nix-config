#| # Kitty SSH background tint
#|
#| Tint Kitty during SSH so remote sessions stand out without asking the remote
#| host to emit Kitty controls. A tab bar highlight stays visible if `run0` resets
#| the pane colors. The wrapper preserves SSH’s exit code and skips color changes
#| outside Kitty, under tmux, or when output is redirected.
#|
{
  pkgs,
  lib,
  inputs,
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
  environment.systemPackages = [
    # color changing SSH
    (mkNuScript {
      file = ./kitty-ssh.nu;
      runtimeInputs = with pkgs; [
        openssh
      ];
    })
  ];

  userconfig.programs.kitty.extraConfig = ''
    watcher ${./kitty-ssh-colors.py}
  '';

  #| Alias `ssh` to `kitty-ssh` (`^ssh` still bypasses the tint).
  userconfig.xdg.configFile."nushell/autoload/kitty-ssh.nu".text = ''
    alias ssh = kitty-ssh
  '';
}
