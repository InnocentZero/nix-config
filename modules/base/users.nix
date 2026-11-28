#| # One shared account, separate host passwords
#|
#| I use the same login name, home directory, and SSH public key on nixpad and
#| nixbox, so the shared account settings live in one place. Each host supplies
#| its own password hash: the same account doesn’t mean the same password.
#|
#| I use `userconfig` so a feature can keep its Home Manager settings next to its
#| system settings without repeating my username. The alias assumes one primary
#| user; the live ISO reuses the public key but has its own login rules.
#|
{
  lib,
  config,
  ...
}:

let
  innocentzero = rec {
    name = "innocentzero";
    home = "/home/${name}";
    description = "literally the only user ever";
    extraGroups = [ "wheel" ];
    #| Public key shared with the headless server and live installer.
    sshPubkey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAII0kQzyb9RiJGP1HBlyOSqFl3VnQkDEiv5NRdvsrOOZ+";
  };
in
{
  imports = [
    #| Map `userconfig.*` to `home-manager.users.<name>.*`.
    (lib.mkAliasOptionModule
      [ "userconfig" ]
      [ "home-manager" "users" innocentzero.name ]
    )
  ];

  options.user = lib.mkOption {
    type = lib.types.submodule {
      #| Allow account fields without declaring an option for each one.
      freeformType = lib.types.attrsOf lib.types.anything;
      #| Merge group lists so roles can add access without replacing `wheel`.
      options.extraGroups = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
      };
    };
  };

  config.user = innocentzero;
}
