#| # Nix downloads and store maintenance
#|
#| I want rebuilds to reuse cached packages instead of compiling or copying
#| them unnecessarily, and I want old generations to stop piling up on disk.
#| These settings help with downloads and disk space, not evaluation speed.
#|
{
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    #| Let remote builders fetch cached dependencies instead of waiting for the client to upload them.
    builders-use-substitutes = true;
    #| Allow more concurrent HTTP transfers to better use the link when fetching many store paths.
    http-connections = 50;
  };
  #| Every week, prune generations older than 30 days and reclaim unreferenced store paths.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };
  #| Hard-link identical store files on a timer to save disk space without checking every write.
  nix.optimise.automatic = true;
}
