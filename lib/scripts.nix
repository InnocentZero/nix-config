#| # Nushell script packaging
#|
#| Builder for nu scripts. List
#| the tools it calls in `runtimeInputs` so the script doesn’t depend on them
#| already being on my `PATH`
#|
{ pkgs, lib }:

{
  mkNuScript =
    {
      file,
      #| Extra tools to prepend to `PATH` when the script runs
      runtimeInputs ? [ ],
    }:

    let
      name = lib.removeSuffix ".nu" (builtins.baseNameOf (toString file));
      script = pkgs.writeTextFile {
        inherit name;
        destination = "/bin/${name}";
        executable = true;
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

      postBuild = ''
        wrapProgram $out/bin/${name} \
          --prefix PATH : "${lib.makeBinPath (runtimeInputs ++ [ pkgs.nushell ])}"
      '';

      #| Lets `lib.getExe` find the command
      meta.mainProgram = name;
    };
}
