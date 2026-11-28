#| # Sable Next on stock Electron
#|
#| I unpack the architecture-matched, hash-pinned `.deb` and run its ASAR on the
#| cached nixpkgs Electron. Patch native helpers as needed and point the desktop
#| entry at the same wrapper as the CLI, so launches behave consistently. The `nix`
#| package marker lets Nix own updates and desktop files.
#|
#| - [ ] Remove this repack once the
#|   [upstream package](https://github.com/NixOS/nixpkgs/pull/573087) is available in
#|   the pinned nixpkgs.
#|
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  dpkg,
  electron_45,
  libpulseaudio,
  libx11,
  libxcb,
  libxkbcommon,
  makeWrapper,
  pipewire,
  xdg-utils,
}:

# Repackages upstream's prebuilt Electron release resources with nixpkgs's
# Electron 45 (matching NixOS/nixpkgs#573087 until it lands upstream).
let
  srcs = {
    x86_64-linux = {
      arch = "amd64";
      hash = "sha512-8nDsFvLzBS/Kc6sI7XcVId/mfIoaR+FbtMWBDtq8nVps9ianr1qfeDTUYBD2mO5mMlMAgFejbQ5eNGwr7H3G0Q==";
    };
    aarch64-linux = {
      arch = "arm64";
      hash = "sha512-T01vqnfKDxdWoJOTSZnH0rIQvHlB96SU8sk0CPvK0cTI5FVQ59G0hVORuoaVKJDMp81VKAX2HXHCLIUQM55tzA==";
    };
  };

  platformSrc =
    srcs.${stdenv.hostPlatform.system}
      or (throw "sable-next: unsupported system ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation (finalAttrs: {
  pname = "sable-next";
  version = "26.11.2";

  src = fetchurl {
    url = "https://git.sable.moe/SableClient/sable-next/releases/download/v${finalAttrs.version}/sable-${finalAttrs.version}-${platformSrc.arch}.deb";
    inherit (platformSrc) hash;
  };

  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
    makeWrapper
  ];

  buildInputs = [
    libpulseaudio
    libx11
    libxcb
    libxkbcommon
    pipewire
    (lib.getLib stdenv.cc.cc)
  ];

  #| **Embedded payload** (L1 is the first line after the opening delimiter):
  #| - **L1:** Run `preUnpack` hooks.
  #| - **L2:** Extract `.deb` contents into the build dir.
  #| - **L3:** Run `postUnpack` hooks.
  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x "$src" .
    runHook postUnpack
  '';

  #| **Embedded payload** (L1 is the first line after the opening delimiter):
  #| - **L1:** Run `preInstall` hooks.
  #| - **L3:** Create `$out/share/sable`.
  #| - **L4:** Copy `/opt/Sable/resources/.` (skipping upstream's bundled Electron binary).
  #| - **L5:** Note explaining the `package-type` marker.
  #| - **L6:** Write `nix` into `package-type` so Sable disables self-updates/desktop integration.
  #| - **L8:** Wrap `electron_45` as `$out/bin/sable-next`.
  #| - **L9:** Pass `$out/share/sable/app.asar`.
  #| - **L10:** Default `ELECTRON_FORCE_IS_PACKAGED=1` for stock Electron.
  #| - **L11:** Preserve `argv[0]`.
  #| - **L12:** Prepend `xdg-utils` to `PATH`.
  #| - **L14:** Copy upstream icons into `$out/share/icons`.
  #| - **L15:** Copy upstream `.desktop` files into `$out/share/applications`.
  #| - **L16:** Loop over installed `.desktop` entries.
  #| - **L17:** Patch each `.desktop` file in place.
  #| - **L18:** Rewrite `/opt/Sable/sable` to `$out/bin/sable-next` (failing loudly if missing).
  #| - **L19:** Close loop.
  #| - **L21:** Run `postInstall` hooks.
  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/sable
    cp -r opt/Sable/resources/. $out/share/sable
    # Tells Sable that Nix manages the desktop entry and updates.
    echo nix > $out/share/sable/package-type

    makeWrapper ${lib.getExe electron_45} $out/bin/sable-next \
      --add-flags $out/share/sable/app.asar \
      --set-default ELECTRON_FORCE_IS_PACKAGED 1 \
      --inherit-argv0 \
      --prefix PATH : "${lib.makeBinPath [ xdg-utils ]}"

    cp -r usr/share/icons $out/share/icons
    cp -r usr/share/applications $out/share/applications
    for f in $out/share/applications/*.desktop; do
      substituteInPlace "$f" \
        --replace-fail "/opt/Sable/sable" "$out/bin/sable-next"
    done

    runHook postInstall
  '';

  meta = {
    description = "Desktop client for Sable, a Matrix client";
    homepage = "https://git.sable.moe/SableClient/sable-next";
    changelog = "https://git.sable.moe/SableClient/sable-next/src/tag/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.agpl3Plus;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "sable-next";
    platforms = builtins.attrNames srcs;
  };
})
