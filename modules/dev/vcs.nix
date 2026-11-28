#| # Git and Jujutsu signing
#|
#| I share my commit identity and trusted public keys across both machines, so either
#| can verify signatures. Only nixpad signs because that’s where my SSH agent runs;
#| nixbox can still commit without it.
#|
{
  config,
  lib,
  pkgs,
  ...
}:

{
  #| Gate signing without disabling verification.
  options.vcs.signCommits = lib.mkEnableOption "SSH commit signing";

  config.userconfig.programs =
    let
      user = {
        email = "1nn0c3n7z3r0@proton.me";
        name = "InnocentZero";
      };
      signingPublicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDSQIPxvwa2jnJA6K6spjNIAROxTVHU3ha15Gwxe/IE8";
      #| **Embedded payload** (L1 is the first line after the opening delimiter):
      #| - **L1:** Map author email principal to trusted Ed25519 public key.
      allowedSigners = pkgs.writeText "allowed_signers" ''
        ${user.email} ${signingPublicKey}
      '';
    in
    {
      git = {
        enable = true;
        settings = lib.mkMerge [
          {
            inherit user;
            gpg.format = "ssh";
            gpg.ssh.allowedSignersFile = "${allowedSigners}";
          }
          (lib.mkIf config.vcs.signCommits {
            # "key::" + a public key makes ssh-keygen ask the agent to sign,
            # so there is no passphrase prompt per commit
            user.signingKey = "key::${signingPublicKey}";
            commit.gpgsign = true;
            tag.gpgSign = true;
          })
        ];
      };

      jujutsu = {
        enable = true;
        settings = lib.mkMerge [
          {
            inherit user;
            signing.backends.ssh.allowed-signers = "${allowedSigners}";
          }
          (lib.mkIf config.vcs.signCommits {
            signing = {
              backend = "ssh";
              key = signingPublicKey;
              # don't re-sign on every rewrite (rebase, squash, ...);
              # commits are signed once, when pushed
              behavior = "drop";
            };
            revsets.git-sign-on-push = "~signed() & mine()";
          })
        ];
      };

      delta = {
        enable = true;
        enableJujutsuIntegration = true;

        options = {
          line-numbers = true;
          side-by-side = true;
          navigate = true;
        };
      };
    };
}
