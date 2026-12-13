#| # Ok, so we're doing this huh
#|
#| - This started as a laptop flake; adding the server was a major pain in the ass.
#| - Exposes NixOS hosts (`nixpad`, `nixbox`), a standalone live installer, a
#|   Rust flake template, and some local packages.
#| - Inputs **MUST** share the root `nixpkgs` pin
#| - `packages/` is reserved for actual upstream repacks that are not packaged yet/dont have
#|    a binary installer flake
#| - The aims are:
#|   - No desktop builds of packages
#|   - minimal/fast downloads if possible
#|   - As less clutter everywhere as possible
#| - The current assumption is that everything runs on the same kind of device, AMD64 linux
#|
#| ## Extractable `#|` doc comments
#|
#| The goal here is inline, line-by-line notes plus architectural history in Markdown
#| that can be extracted later (should get around to writing the doc generator).
#|
#| These can be parsed and pretty-displayed with the [nix-comment-markdown](https://github.com/InnocentZero/nix-comment-markdown) plugin.
{
  description = "nixpad and nixbox NixOS configurations";

  inputs = {
    #| NixOS unstable channel tarball (isabel had a post on this somewhere on bluesky)
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    #| Compose-to-systemd module for the server (I don't want to native-fy my dockers...)
    docker-compose-services = {
      url = "github:benjamingwynn/docker-compose-services.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #| Wayland wallpaper tool (I'm a wallpaper jynkie :))
    skwd-wall = {
      url = "github:liixini/skwd-wall/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #| Flatpak, but not quite
    nixpak = {
      url = "github:nixpak/nixpak";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #| Secure boot
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #| Markdown formatter based on topiary
    topiary-markdown = {
      url = "github:InnocentZero/topiary-markdown-fmt";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #| Home Manager
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      #| This flake itself, for relative paths and self-references
      self,
      nixpkgs,
      ...
    }@inputs:
    let
      #| Target architecture for all hosts here
      #| I don't see myself using other systems in the near future isabel
      system = "x86_64-linux";

      #| Host builder
      mkHost = import ./lib/mkHost.nix {
        inherit
          inputs
          nixpkgs
          self
          system
          ;
      };
    in
    {
      #| Starter templates for `nix flake init`.
      #| dev templates
      templates = {
        #| Standalone Rust project template.
        rust = {
          path = ./modules/dev/templates/rust;
          description = "Rust project template";
        };

        default = self.templates.rust;
      };

      #| Packages, one per ./packages/<name>/package.nix
      #| Overlay them on the default nixpkgs package set
      overlays.default =
        final: _:
        #| Auto-discover `./packages/<name>/package.nix` recipes.
        nixpkgs.lib.packagesFromDirectoryRecursive {
          #| Resolve deps against the final overlaid package set.
          inherit (final) callPackage;
          directory = ./packages;
        };
      #| Standalone `nix build` targets for local packages.
      packages.${system} =
        nixpkgs.lib.packagesFromDirectoryRecursive {
          #| Standard `callPackage` from pinned nixpkgs.
          inherit (nixpkgs.legacyPackages.${system}) callPackage;
          directory = ./packages;
        }
        #| Also expose the live installer ISO image (as something "like a package")
        // {
          iso = self.nixosConfigurations.iso.config.system.build.isoImage;
        };

      #| Tree-wide Nix formatter for `nix fmt`.
      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt-tree.override {
        settings.formatter.nixfmt.options = [
          "--width"
          "80"
        ];
      };

      #| `nix develop` gives the same formatter and linters the checks run, so
      #| failures can be fixed locally before CI sees them
      devShells.${system}.default =
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        pkgs.mkShellNoCC {
          packages = [
            self.formatter.${system}
            pkgs.deadnix
            pkgs.statix
            pkgs.nixd
          ];
        };

      #| Formatting and static-analysis checks for `nix flake check`
      checks.${system} =
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          #| Verify all Nix files match the repo's `nix fmt` formatting
          formatting = pkgs.runCommand "check-formatting" { } ''
            cp -r ${self} src
            chmod -R u+w src
            ${nixpkgs.lib.getExe self.formatter.${system}} \
              --fail-on-change --no-cache --tree-root ./src
            touch $out
          '';

          #| Fail on unused bindings, arguments, or imports
          deadnix = pkgs.runCommand "check-deadnix" { } ''
            ${nixpkgs.lib.getExe pkgs.deadnix} --fail ${self}
            touch $out
          '';

          #| Fail on Nix antipatterns and legacy syntax
          statix = pkgs.runCommand "check-statix" { } ''
            ${nixpkgs.lib.getExe pkgs.statix} check -c ${self}/statix.toml ${self}
            touch $out
          '';
        };

      # System config
      #| Named NixOS configurations for `nixos-rebuild`
      nixosConfigurations = {
        #| Daily-driver laptop
        nixpad = mkHost "nixpad";
        #| Headless home server
        nixbox = mkHost "nixbox";

        #| Standalone installer
        iso = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [
            #| Target the same x86_64-linux platform as the installed hosts
            { nixpkgs.hostPlatform = system; }
            #| Minimal SSH-ready live ISO config
            ./hosts/iso
          ];
        };
      };
    };
}
