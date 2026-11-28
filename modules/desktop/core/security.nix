#| # Desktop prompts and keyring
#|
#| I use Soteria for graphical Polkit prompts and GNOME Keyring for apps that need
#| Secret Service. Polkit itself belongs in the shared base, and I leave the
#| keyring’s SSH agent off so `rbw` handles keys and signing.
#|
{ pkgs, config, ... }:

{
  # enable gnome-keyring for secure storage
  services.gnome.gnome-keyring.enable = true;
  # Don't use its SSH agent
  services.gnome.gcr-ssh-agent.enable = false;

  security.soteria.enable = true;
  userconfig.xdg.configFile."soteria/style.css".source = ./soteria.css;
}
