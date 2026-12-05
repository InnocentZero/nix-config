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
#| Every field is a typed option, so a typo like `my.user.hashedPasword` or a
#| host that forgets its password hash fails evaluation instead of slipping
#| through.
#|
{
  lib,
  ...
}:

let
  inherit (lib) mkOption types;
  keys = import ./keys.nix;
  #| Read by the `userconfig` alias at import time, before `config` exists,
  #| which is why `my.user.name` is read-only.
  name = "innocentzero";
in
{
  imports = [
    #| Map `userconfig.*` to `home-manager.users.<name>.*`.
    (lib.mkAliasOptionModule [ "userconfig" ] [ "home-manager" "users" name ])
  ];

  options.my.user = {
    name = mkOption {
      type = types.passwdEntry types.str;
      default = name;
      readOnly = true;
      description = "Login name of the only user.";
    };
    home = mkOption {
      type = types.path;
      default = "/home/${name}";
      description = "Home directory.";
    };
    description = mkOption {
      type = types.passwdEntry types.str;
      default = "literally the only user ever";
      description = "GECOS field.";
    };
    #| Merge group lists so roles can add access without replacing `wheel`.
    extraGroups = mkOption {
      type = types.listOf types.str;
      default = [ ];
      description = "Supplementary groups, merged across modules.";
    };
    #| No default: each host must supply its own.
    hashedPassword = mkOption {
      type = types.passwdEntry types.str;
      description = "Host-specific password hash (`mkpasswd`).";
    };
    #| Public key shared with the headless server and live installer.
    sshPubkey = mkOption {
      type = types.singleLineStr;
      default = keys.login;
      description = "SSH login public key.";
    };
    #| Commit-signing key that every host trusts.
    signingPubkey = mkOption {
      type = types.singleLineStr;
      default = keys.signing;
      description = "SSH commit-signing public key.";
    };
  };

  #| Set alongside the default so roles can append, not replace.
  config.my.user.extraGroups = [ "wheel" ];
}
