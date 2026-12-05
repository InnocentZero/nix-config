#| # My amazing flake: two installed hosts, an independent installer, and reusable packages
#|
#| - This started as a laptop flake; adding the server was a major pain in the ass.
#| - Exposes separate NixOS hosts (`nixpad`, `nixbox`), a standalone live installer, a
#|   Rust flake template, and local packages.
#| - Inputs share the root `nixpkgs` pin
#| - `packages/` is reserved for actual upstream repacks that are not packaged yet/dont have
#|    a binary installer flake
#| - The aims are:
#|   - No desktop builds of packages
#|   - minimal/fast downloads if possible
#|   - As less clutter everywhere as possible
#| - One-off overrides stay local instead of clobbering global overlay names.
#| - The current assumption is that everything runs on the same kind of device, AMD64 linux
#|
#| ## Extractable `#|` doc comments
#|
#| The goal here is inline, line-by-line notes plus architectural history in Markdown
#| that can be extracted later.
#|
#| These can be parsed and pretty-displayed with the [nix-comment-markdown](https://github.com/InnocentZero/nix-comment-markdown) plugin.
{
  description = "nixpad and nixbox NixOS configurations";

  inputs = {
    #| NixOS unstable channel tarball (actual revision lives in the lock file).
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    #| Compose-to-systemd module for the server.
    docker-compose-services = {
      url = "github:benjamingwynn/docker-compose-services.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #| Wayland wallpaper tool (`nix` branch).
    skwd-wall = {
      url = "github:liixini/skwd-wall/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #| Per-app Bubblewrap sandboxing for apps.
    nixpak = {
      url = "github:nixpak/nixpak";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #| Tagged Lanzaboote release for declarative Secure Boot.
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #| Share the nixpkgs pin for the prebuilt Markdown formatter.
    topiary-markdown = {
      url = "github:InnocentZero/topiary-markdown-fmt";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #| Home Manager imported as a NixOS module.
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  #| Flake outputs built from the locked inputs.
  outputs =
    {
      #| This flake itself, for relative paths and self-references.
      self,
      #| Pinned package set and module library.
      nixpkgs,
      ...
      #| Bind the full input attrset as `inputs`.
    }@inputs:
    let
      # I don't see myself using system in the near future isabel
      #| Target architecture for all hosts here, regardless of the evaluator's OS.
      system = "x86_64-linux";

      #| Host builder pre-bound with flake inputs and target system.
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
      # dev templates
      #| Starter templates for `nix flake init`.
      templates = {
        #| Standalone Rust project template.
        rust = {
          path = ./modules/dev/templates/rust;
          description = "Rust project template";
        };

        default = self.templates.rust;
      };

      # Packages, one per ./packages/<name>/package.nix
      #| # Overlays
      #|
      #| **Overlays** add or replace entries in a Nixpkgs package set (`pkgs`).
      #| Use one when a local package should be available as `pkgs.<name>`, or when
      #| everything using that package set should see the same replacement.
      #|
      #| Write `final: prev: { ... }`, returning only the entries you want to change.
      #| `final` sees all overlays; use it for dependencies. `prev` sees the set
      #| before this overlay; use `prev.foo` to override `foo` without referring
      #| to your own result. This overlay doesn't need `prev`, so it uses `_`.
      #| Exporting an overlay doesn't apply it: `lib/mkHost.nix` adds this one to
      #| `nixpkgs.overlays` for the installed hosts.
      #|
      #| ## **How they're evaluated**
      #|
      #| Nixpkgs layers overlays in list order. Each overlay's result is merged
      #| on top of `prev`, so the last definition of a name wins. Every overlay
      #| gets the same `final`: the package set being defined, including changes
      #| from later overlays. Nix evaluates package definitions as needed; applying
      #| an overlay doesn't build anything.
      #|
      #| **Skip it for one-offs.** Install normal packages directly. Customize a
      #| package for one consumer with `.override` or `.overrideAttrs` there, or
      #| use `packages.<system>` if you only need a standalone `nix build` target.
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
        #| Also expose the live installer ISO image directly.
        // {
          iso = self.nixosConfigurations.iso.config.system.build.isoImage;
        };

      # Formatter
      #| Tree-wide Nix formatter for `nix fmt`.
      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt-tree.override {
        settings.formatter.nixfmt.options = [
          "--width"
          "80"
        ];
      };

      # Dev shell
      #| `nix develop` gives the same formatter and linters the checks run, so
      #| failures can be fixed locally before CI sees them. No git hooks: jj
      #| doesn't run them.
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

      # Checks
      #| Formatting and static-analysis checks for `nix flake check`.
      checks.${system} =
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          #| Verify all Nix files match the repo's `nix fmt` formatting.
          formatting = pkgs.runCommand "check-formatting" { } ''
            cp -r ${self} src
            chmod -R u+w src
            ${nixpkgs.lib.getExe self.formatter.${system}} \
              --fail-on-change --no-cache --tree-root ./src
            touch $out
          '';

          #| Fail on unused bindings, arguments, or imports.
          deadnix = pkgs.runCommand "check-deadnix" { } ''
            ${nixpkgs.lib.getExe pkgs.deadnix} --fail ${self}
            touch $out
          '';

          #| Fail on Nix antipatterns and legacy syntax.
          statix = pkgs.runCommand "check-statix" { } ''
            ${nixpkgs.lib.getExe pkgs.statix} check -c ${self}/statix.toml ${self}
            touch $out
          '';
        };

      # System config
      #| Named NixOS configurations for `nixos-rebuild`.
      nixosConfigurations = {
        #| Daily-driver laptop.
        nixpad = mkHost "nixpad";
        #| Headless home server.
        nixbox = mkHost "nixbox";

        #| Standalone installer—kept separate so it doesn't inherit host accounts or services.
        iso = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [
            #| Target the same x86_64-linux platform as the installed hosts.
            { nixpkgs.hostPlatform = system; }
            #| Minimal SSH-ready live ISO config.
            ./hosts/iso
          ];
        };
      };
    };
}
