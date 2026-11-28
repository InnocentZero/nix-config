#| # Rust development shell template
#|
#| I use a project shell so compiler and editor versions don’t change with host
#| upgrades. The template respects `rust-toolchain.toml` when present and otherwise
#| uses the locked stable toolchain. It works on Linux and Apple Silicon.
#|
{
  description = "Rust development template";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";

    rust-overlay.url = "github:oxalica/rust-overlay";
    rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      rust-overlay,
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      devShells = forAllSystems (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [
              rust-overlay.overlays.default
            ];
          };

          toolchain =
            if builtins.pathExists ./rust-toolchain.toml then
              pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml
            else
              pkgs.rust-bin.stable.latest.default.override {
                extensions = [
                  "rust-src"
                  "rustfmt"
                  "clippy"
                ];
              };
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              toolchain
              rust-analyzer

              pkg-config

              cargo-edit
              cargo-watch
              cargo-nextest
            ];

            RUST_SRC_PATH = "${toolchain}/lib/rustlib/src/rust/library";
          };
        }
      );
    };
}
