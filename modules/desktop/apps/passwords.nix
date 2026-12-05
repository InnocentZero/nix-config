#| # Bitwarden and SSH keys
#|
#| I use `rbw` for my desktop vault and SSH signing, without making login or server
#| services depend on the vault. It uses Bitwarden’s EU endpoints and locks after
#| five minutes. I keep Radicale’s separate password prompt and leave passwords and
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
