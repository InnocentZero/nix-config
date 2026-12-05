#| # XDG paths for shared tools
#|
#| I keep settings, data, history, and caches in XDG directories instead of
#| scattering dotfiles across my home. For tools that don’t follow XDG on their
#| own, I pass the paths Home Manager resolves. I let Home Manager generate
#| config files and use user tmpfiles for private directories that need writes.
#|
#| Changing a path doesn’t move existing files. When I move one, I check the
#| data and permissions and make sure both login shells and desktop apps see
#| the new path. Desktop folders like Downloads are configured separately.
#|
{
  lib,
  config,
  ...
}:

let
  xdg = config.userconfig.xdg;
in
#| Merge each tool’s session variables and tmpfiles rules without a shared block.
lib.mkMerge [
  {
    nix.settings.use-xdg-base-directories = true;
    #| Use locked flake inputs instead of legacy channels.
    nix.channel.enable = false;

    userconfig.xdg.enable = true;
  }

  # bash
  {
    systemd.user.tmpfiles.rules = [
      #| Keep shell history in a writable directory accessible only to its owner.
      "d ${xdg.stateHome}/bash 0700 - - -"
    ];

    userconfig.home.sessionVariables.HISTFILE = "${xdg.stateHome}/bash/history";
  }

  # inputrc
  {
    userconfig.home.sessionVariables.INPUTRC = "${xdg.configHome}/readline/inputrc";

    userconfig.xdg.configFile."readline/inputrc".text = "set editing-mode vi";

  }

  # wget
  {
    userconfig.home.sessionVariables.WGETRC = "${xdg.configHome}/wgetrc";

    # wgetrc doesn't support environment variables
    #| Write the resolved HSTS path into `wgetrc` when generating it.
    userconfig.xdg.configFile.wgetrc.text =
      "hsts-file = ${xdg.stateHome}/wget-hsts";
  }

  # gnupg
  {
    systemd.user.tmpfiles.rules = [
      #| GnuPG needs a private, writable directory for its keys.
      "d ${xdg.dataHome}/gnupg 0700 - - -"
    ];
    userconfig.home.sessionVariables.GNUPGHOME = "${xdg.dataHome}/gnupg";
  }

  # docker
  {
    #| Moves Docker CLI settings only; daemon storage stays put.
    userconfig.home.sessionVariables.DOCKER_CONFIG = "${xdg.configHome}/docker";
  }

  # python
  {
    userconfig.home.sessionVariables = {
      PYTHON_HISTORY = "${xdg.stateHome}/python_history";
      #| Keep bytecode caches out of source trees.
      PYTHONPYCACHEPREFIX = "${xdg.cacheHome}/python";
      PYTHONUSERBASE = "${xdg.dataHome}/python";
    };
  }

  # rust
  {
    userconfig.home.sessionVariables = {
      RUSTUP_HOME = "${xdg.dataHome}/rustup";
      CARGO_HOME = "${xdg.dataHome}/cargo";
    };
  }
]
