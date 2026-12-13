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
      #| Prompt for the vault password in the terminal.
      pinentry = pkgs.pinentry-tty;
    };
  };

  userconfig.home.sessionVariables.SSH_AUTH_SOCK = "$XDG_RUNTIME_DIR/rbw/ssh-agent-socket";
}
