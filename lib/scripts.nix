#| # Nushell script packaging
#|
#| I use `mkNuScript` to turn a checked-in `.nu` file into a command. I list
#| the tools it calls in `runtimeInputs` so the script doesn’t depend on them
#| already being on my `PATH`.
#|
{ pkgs, lib }:

{
  mkNuScript =
    {
      file,
      #| Extra tools to prepend to `PATH` when the script runs.
      runtimeInputs ? [ ],
    }:

    let
      name = lib.removeSuffix ".nu" (builtins.baseNameOf (toString file));
      script = pkgs.writeTextFile {
        inherit name;
        destination = "/bin/${name}";
        executable = true;
        #| **L1:** Use the Nix store’s Nushell as the interpreter.
        #| **L2:** Copy the script body verbatim.
        text = ''
          #!${lib.getExe pkgs.nushell}
          ${builtins.readFile file}
        '';
      };
    in

    pkgs.symlinkJoin {
      inherit name;

      paths = [ script ];

      nativeBuildInputs = [ pkgs.makeBinaryWrapper ];

      #| **L1:** Wrap the installed command.
      #| **L2:** Put the declared tools and Nushell ahead of the caller’s `PATH`.
      postBuild = ''
        wrapProgram $out/bin/${name} \
          --prefix PATH : "${lib.makeBinPath (runtimeInputs ++ [ pkgs.nushell ])}"
      '';

      #| Lets `lib.getExe` find the command.
      meta.mainProgram = name;
    };
}
