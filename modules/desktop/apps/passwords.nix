#| # Bitwarden and SSH keys
#|
#| Use `rbw` for the desktop vault and SSH signing
#| Keep Radicale’s separate password prompt and leave passwords and
#| private keys out of Nix.
#|
{ pkgs, ... }:
{
  userconfig.programs.rbw = {
    enable = true;
    settings = {
      email = "1nn0c3n7z3r0@proton.me";
      base_url = "https://api.bitwarden.eu";
      identity_url = "https://identity.bitwarden.eu";
      lock_timeout = 300;
      #| Use the same graphical prompt for vault unlocks and SSH approvals.
      pinentry = pkgs.pinentry-qt;
    };
  };

  userconfig.home.sessionVariables.SSH_AUTH_SOCK = "$XDG_RUNTIME_DIR/rbw/ssh-agent-socket";
}
