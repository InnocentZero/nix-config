#| # Notes and documents
#|
#| I keep the tools for writing, formatting, and previewing notes together on my
#| laptop, separate from the shared CLI setup.
#|
{
  pkgs,
  config,
  ...
}:
{
  environment.systemPackages = with pkgs; [
    zk
    pandoc

    # For doc/report based stuff
    typst
    typstyle
    tinymist
  ];

  userconfig.home.sessionVariables.ZK_NOTEBOOK_DIR = "${config.my.user.home}/${config.my.user.name}s_coven/my_home";
}
