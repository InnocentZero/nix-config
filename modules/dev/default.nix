#| # Shared development tools
#|
#| I keep shells, editing, version control, and basic CLI utilities available on both
#| hosts. The laptop opts into heavier tools and notes separately.
#|
let
  devModules = [
    "nushell"
    "vcs"
    "nvim"
    "terminal_utils"
  ];
in
{
  imports = map (name: ./. + "/${name}.nix") devModules;
}
