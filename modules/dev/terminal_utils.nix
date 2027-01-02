#| # Shared terminal utilities
#|
#| Keep everyday CLI tools on both hosts rather than maintaining two lists.
#| `bottom` already covers process monitoring; desktop openers and portals belong to
#| the desktop role. A command needed by just one script belongs in its
#| `runtimeInputs`.
#|
{ pkgs, lib, ... }:

lib.mkMerge [
  {
    environment.systemPackages = with pkgs; [
      #| archive utilities
      zip
      unzip
      _7zip-zstd
      gnutar

      #| fallback editor (nano ewww)
      vim

      #| Basic utilities
      fd
      zoxide
      ripgrep
      # fclones
      bottom

      #| lol, lmao even
      fastfetch
      nyancat

      #| multimedia swiss army knives
      imagemagick
      ffmpeg
    ];
  }

  #| pagers
  {
    environment.systemPackages = with pkgs; [
      bat
      man
    ];

    userconfig.home.sessionVariables = {
      MANPAGER = "sh -c 'col -bx | bat -l man -p'";
      #| Skip groff color escapes so the man-page pager can highlight clean text.
      MANROFFOPT = "-c";
    };
  }
]
