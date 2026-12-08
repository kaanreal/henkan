{
  appimageTools,
  fetchurl,
  ffmpeg-headless,
  glibc,
  lib,
  stdenv,
  writeShellScriptBin,
}:

let
  pname = "henkan";
  version = "1.9.0";
  src = fetchurl {
    url = "https://github.com/kaanreal/henkan/releases/download/v${version}/Henkan-v${version}-linux.AppImage";
    hash = "sha256-CHLGh4lfhfSVFVepIcuj8b8nEwQdpPKbzoOWb3FJK1M=";
  };
  appimageContents = appimageTools.extract { inherit pname version src; };
  meta = {
    description = "osu!mania and Etterna map and skin converter";
    homepage = "https://henkan.kaan.moe/";
    downloadPage = "https://github.com/kaanreal/henkan/releases";
    license = lib.licenses.mit;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "henkan";
  };
in
appimageTools.wrapType2 {
  inherit pname version src meta;

  extraPkgs = pkgs: [ pkgs.ffmpeg-headless ];
  extraInstallCommands = ''
    install -Dm644 ${appimageContents}/usr/share/applications/Henkan.desktop \
      $out/share/applications/henkan.desktop
    substituteInPlace $out/share/applications/henkan.desktop \
      --replace-fail "Exec=henkan" "Exec=$out/bin/henkan"

    for icon in ${appimageContents}/usr/share/icons/hicolor/*/apps/henkan.png; do
      destination="''${icon#${appimageContents}/}"
      install -Dm644 "$icon" "$out/$destination"
    done
  '';

  passthru.cli = (writeShellScriptBin "henkan-cli" ''
    export PATH=${lib.makeBinPath [ ffmpeg-headless ]}:"$PATH"
    # Rewriting the released executable's ELF headers can cause a startup crash.
    exec ${glibc}/lib/ld-linux-x86-64.so.2 \
      --library-path ${lib.makeLibraryPath [ stdenv.cc.cc.lib glibc ]} \
      ${appimageContents}/usr/bin/henkan-cli "$@"
  '').overrideAttrs {
    inherit version;
    meta = meta // {
      description = "Command-line osu!mania and Etterna map converter";
      mainProgram = "henkan-cli";
    };
  };
}
