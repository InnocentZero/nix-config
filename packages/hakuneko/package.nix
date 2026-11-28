#| # HakuNeko on stock Electron
#|
#| I use the pinned ZIP for JavaScript resources only and run them on nixpkgs
#| Electron, avoiding a Snap or a separate Electron build. The upstream app assumes
#| it can write next to itself. Redirect profile and user-agent data to writable
#| Electron state instead of patching files in the store at runtime.
#|
{
  lib,
  stdenvNoCC,
  fetchurl,
  copyDesktopItems,
  electron_45,
  makeDesktopItem,
  makeWrapper,
  unzip,
  xdg-utils,
}:

# Extracts upstream's prebuilt pure-JS HaruNeko (next-gen HakuNeko) bundle
# from the portable zip archive (avoiding snaps and local builds) and runs it
# on nixpkgs's Electron 45 with native Wayland support.
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "hakuneko";
  version = "260903T1833";

  src = fetchurl {
    url = "https://github.com/manga-download/haruneko/releases/download/${finalAttrs.version}/hakuneko-electron-v44.1.1-win32-x64.zip";
    hash = "sha256-kmYYfVGpZnrY4swEUxg7iRfDKkh5R0Hvj4JNTN0n7GY=";
  };

  dontConfigure = true;
  dontBuild = true;

  nativeBuildInputs = [
    copyDesktopItems
    makeWrapper
    unzip
  ];

  #| **Embedded payload** (L1 is the first line after the opening delimiter):
  #| - **L1:** Run `preUnpack` hooks.
  #| - **L2:** Quietly unzip only `resources/app/*`.
  #| - **L3:** Run `postUnpack` hooks.
  unpackPhase = ''
    runHook preUnpack
    unzip -q "$src" "hakuneko-electron-v44.1.1-win32-x64/resources/app/*"
    runHook postUnpack
  '';

  #| ## Wayland over SSH
  #| Gate Ozone and IME flags on `WAYLAND_DISPLAY`. Waypipe supplies that socket even
  #| when SSH still reports `XDG_SESSION_TYPE=tty`; other launches stay unchanged.
  #|
  #| **Embedded payload** (L1 is the first line after the opening delimiter):
  #| - **L1:** Run `preInstall` hooks.
  #| - **L3:** Create `$out/share/hakuneko`.
  #| - **L4:** Copy extracted `resources/app/.` (including dotfiles) into `$out/share/hakuneko`.
  #| - **L6–L7:** Note explaining XDG `userData` vs. portable `/nix/store` path.
  #| - **L8:** Patch `package.json` in place.
  #| - **L9:** Set `"user-data-dir": null` (failing loudly if upstream string shifts).
  #| - **L11–L12:** Note explaining writable User-Agent persistence in `userData`.
  #| - **L13:** Patch `main.js` in place.
  #| - **L14:** Exact-match guard for write target.
  #| - **L15:** Original manifest write path (`package.json` inside `/nix/store`).
  #| - **L16:** Redirect write target to `userData/user-agent.json`.
  #| - **L17:** Exact-match guard for pre-write read.
  #| - **L18:** Original `JSON.parse(readFile(package.json))` before updating User-Agent.
  #| - **L19:** Replace with `{}` since `user-agent.json` only stores the override.
  #| - **L20:** Exact-match guard for User-Agent lookup.
  #| - **L21:** Original manifest lookup (`manifest["user-agent"] ??`).
  #| - **L22:** Read `userData/user-agent.json` first, falling back to `manifest["user-agent"]`.
  #| - **L24:** Wrap `electron_45` as `$out/bin/hakuneko`.
  #| - **L25:** Pass `$out/share/hakuneko` app dir.
  #| - **L26:** Add Wayland + IME flags whenever `WAYLAND_DISPLAY` is non-empty (works over Waypipe).
  #| - **L27:** Default `ELECTRON_FORCE_IS_PACKAGED=1` for stock Electron.
  #| - **L28:** Preserve `argv[0]`.
  #| - **L29:** Prepend `xdg-utils` to `PATH`.
  #| - **L31:** Run `postInstall` hooks.
  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/hakuneko
    cp -r hakuneko-electron-v44.1.1-win32-x64/resources/app/. $out/share/hakuneko

    # Use standard XDG userData (~/.config/hakuneko-electron) instead of
    # portable userdata next to the read-only /nix/store Electron binary.
    substituteInPlace $out/share/hakuneko/package.json \
      --replace-fail '"user-data-dir": "userdata"' '"user-data-dir": null'

    # Persist Cloudflare-bypass User-Agent overrides in userData rather than
    # attempting to rewrite package.json inside read-only /nix/store.
    substituteInPlace $out/share/hakuneko/main.js \
      --replace-fail \
        'node_path.default.resolve(electron.app.getAppPath(), "package.json")' \
        'node_path.default.resolve(electron.app.getPath("userData"), "user-agent.json")' \
      --replace-fail \
        'JSON.parse(await node_fs_promises.default.readFile(file, "utf-8"))' \
        '{}' \
      --replace-fail \
        'manifest["user-agent"] ??' \
        '(await fs_promises.default.readFile(path.default.resolve(electron.app.getPath("userData"), "user-agent.json"), "utf-8").then((s) => JSON.parse(s)["user-agent"]).catch(() => null)) ?? manifest["user-agent"] ??'

    makeWrapper ${lib.getExe electron_45} $out/bin/hakuneko \
      --add-flags $out/share/hakuneko \
      --add-flags "\''${WAYLAND_DISPLAY:+--ozone-platform=wayland --enable-wayland-ime=true --wayland-text-input-version=3}" \
      --set-default ELECTRON_FORCE_IS_PACKAGED 1 \
      --inherit-argv0 \
      --prefix PATH : "${lib.makeBinPath [ xdg-utils ]}"

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "hakuneko";
      desktopName = "HakuNeko";
      genericName = "Manga, Anime & Novel Downloader";
      comment = finalAttrs.meta.description;
      exec = "hakuneko %U";
      icon = "hakuneko";
      categories = [
        "Network"
        "FileTransfer"
      ];
    })
  ];

  meta = {
    description = "Manga, Anime & Novel Downloader";
    homepage = "https://github.com/manga-download/haruneko";
    license = lib.licenses.unlicense;
    sourceProvenance = [ lib.sourceTypes.binaryBytecode ];
    mainProgram = "hakuneko";
    inherit (electron_45.meta) platforms;
  };
})
