#| # Public keys
#|
#| Plain data, not a module: `import` it for the attrset. The account module
#| exposes these through `my.user`, and the live ISO imports this file directly
#| so it gets my login key without the account or Home Manager wiring.
#|
{
  #| SSH login on nixbox and the live installer.
  login = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAII0kQzyb9RiJGP1HBlyOSqFl3VnQkDEiv5NRdvsrOOZ+";
  #| Git and Jujutsu commit signing; verified on every host.
  signing = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDSQIPxvwa2jnJA6K6spjNIAROxTVHU3ha15Gwxe/IE8";
}
