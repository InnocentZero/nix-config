#| # Nushell and Starship
#|
#| Use Nushell on both hosts without making it the login shell. Bash
#| keeps non-interactive SSH compatible, Kitty starts Nushell directly on the laptop,
#| and standalone scripts carry their own interpreter and dependencies.
#|
{
  pkgs,
  lib,
  ...
}:

{
  environment.systemPackages = with pkgs; [
    nushell

    #| for autocompletion
    fish
  ];

  userconfig = {
    xdg.configFile."nushell" = {
      source = ./nushell;
      recursive = true;
    };

    #| Generate the starship init sript via the package itself
    #| Resolve Home Manager's Starship wrapper at runtime so it can add extraPackages to PATH.
    xdg.configFile."nushell/starship.nu".source =
      pkgs.runCommand "starship-nushell.nu" { nativeBuildInputs = [ pkgs.starship ]; }
        ''
          starship init nu > "$out"
          substituteInPlace "$out" --replace-fail '^${lib.getExe pkgs.starship} ' '^starship '
        '';

    #| ## Prompt status
    #| Show Jujutsu only where it’s detected. Leave Git and most toolchain modules
    #| off to avoid duplicate status and noisy version strings.
    #|
    programs.starship = {
      enable = true;
      extraPackages = [ pkgs.jj-starship ];

      settings = {
        status = {
          disabled = false;
          symbol = "";
          format = ''[\[$symbol$common_meaning$signal_name$maybe_int\]]($style) '';
          not_executable_symbol = "";
          not_found_symbol = "";
          sigint_symbol = "";
          signal_symbol = "";
          map_symbol = true;
        };
        cmd_duration = {
          format = ''\[[⏱ $duration]($style)\]'';
        };
        hostname = {
          #| Show the globe only in SSH sessions, including terminals without the
          #| Kitty tint.
          ssh_only = true;
          ssh_symbol = "🌐";
          format = ''\[[$ssh_symbol]($style)\] '';
        };
        os = {
          disabled = false;
          format = ''\[[$symbol]($style)\]'';

          symbols.NixOS = " ";
        };
        custom.jj = {
          when = "jj-starship detect";
          shell = [ "jj-starship" ];
          format = "$output ";
        };
        directory.read_only = " 󰌾 ";
      }
      //
        lib.genAttrs
          [
            "typst"
            "aws"
            "bun"
            "c"
            "cmake"
            "cobol"
            "conda"
            "crystal"
            "daml"
            "dart"
            "deno"
            "docker_context"
            "dotnet"
            "elixir"
            "elm"
            "erlang"
            "fennel"
            "fossil_branch"
            "gcloud"
            "git_branch"
            "git_status"
            "golang"
            "gradle"
            "guix_shell"
            "haskell"
            "haxe"
            "helm"
            "hg_branch"
            "java"
            "julia"
            "kotlin"
            "kubernetes"
            "lua"
            "memory_usage"
            "meson"
            "nim"
            "nix_shell"
            "nodejs"
            "ocaml"
            "opa"
            "openstack"
            "package"
            "perl"
            "php"
            "pijul_channel"
            "pulumi"
            "purescript"
            "python"
            "raku"
            "red"
            "ruby"
            "rust"
            "scala"
            "spack"
            "sudo"
            "swift"
            "terraform"
            "username"
            "vagrant"
            "vlang"
            "zig"
            "solidity"
            "rlang"
            "buf"
          ]
          (_: {
            disabled = true;
          });
    };
  };
}
