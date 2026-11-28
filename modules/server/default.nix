#| # Headless server role
#|
#| I keep Compose services declarative but leave one-time setup to the README
#| checklist. Creating accounts, library paths, and the initial Forgejo/Gollum repo
#| isn’t the same as restoring existing state; scripting a one-off adds ordering and
#| secret-handling work.
#| I use Miniflux for RSS sync and ReactFlux for the browser UI. They get separate
#| Caddy names because browser JavaScript cannot resolve Compose hostnames.
#|
let
  serverModules = [
    "core"
    "caddy"
    "docker"
  ];
in
{
  imports = map (name: ./. + "/${name}.nix") serverModules;
}
