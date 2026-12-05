#| # Workstation development tools
#|
#| I keep debuggers, profilers, and development containers on the laptop. Distrobox
#| uses Podman, but `docker` and its socket still belong to Docker so workloads don’t
#| silently switch engines. Docker group membership is effectively root access.
#|
{
  pkgs,
  lib,
  config,
  ...
}:

lib.mkMerge [
  # debuggers
  {
    environment.systemPackages = with pkgs; [
      gdb
      # This is gdb wrapped with gef, not the standalone script
      gef
      rr
    ];

    userconfig.xdg.configFile = {
      "gdb/gdbearlyinit".text = "set startup-quietly on ";
      #| **Embedded payload** (L1 is the first line after the opening delimiter):
      #| - **L1:** Intel syntax for x86 disassembly.
      #| - **L2:** Disable automatic remote debuginfod fetches.
      "gdb/gdbinit".text = ''
        set disassembly-flavor intel
        set debuginfod enabled off
      '';
    };

    systemd.user.tmpfiles.rules = [
      "d ${config.userconfig.xdg.stateHome}/gdb 0700 - - -"
    ];
    userconfig.home.sessionVariables.GDBHISTFILE = "${config.userconfig.xdg.stateHome}/gdb/history";
  }

  # virtualisation
  {
    virtualisation = {
      docker.enable = true;

      podman = {
        enable = true;
        dockerCompat = false;
        #| Leave the Docker socket to Docker.
        dockerSocket.enable = false;
      };
    };

    my.user.extraGroups = [ "docker" ];

    userconfig.home.sessionVariables.DBX_CONTAINER_MANAGER = "podman";
    environment.systemPackages = [ pkgs.distrobox ];
  }

  # everything else
  {
    environment.systemPackages = with pkgs; [

      # perf (duh)
      perf
      hyperfine

      # memory checks (unsafe rust go brr)
      valgrind

      # remote managers
      forgejo-cli
      github-cli

      # why not lol :p
      tokei
    ];
  }
]
