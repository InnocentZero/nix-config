#| # Shared setup for my installed NixOS hosts
#|
#| I use `mkHost` for `nixpad` and `nixbox` so they share the same base setup
#| and local packages. Each host still lists its own hardware and role modules
#| in `hosts/<name>/default.nix`, so I can see what it runs without guessing.
#| I build the live ISO separately so it doesn’t inherit the installed-host setup.
#|
{
  inputs,
  nixpkgs,
  self,
  system,
}:

name:
nixpkgs.lib.nixosSystem {
  #| Pass `inputs` through `specialArgs` so modules can use them in `imports`.
  specialArgs = { inherit inputs; };
  modules = [
    {
      #| bring the flake into the registry
      nix.registry.system.flake = self;

      #| See https://isabelroses.com/blog/im-not-mad-im-disappointed/#system-and-libnixossystem
      nixpkgs.hostPlatform = system;

      #| My packages, as pkgs.<name>
      nixpkgs.overlays = [ self.overlays.default ];

      #| Use the host directory name as the default hostname, not a hard requirement.
      networking.hostName = nixpkgs.lib.mkDefault name;
    }

    #| Base configuration
    (self + "/modules/base")

    #| My configuration
    (self + "/hosts/${name}")
  ];
}
