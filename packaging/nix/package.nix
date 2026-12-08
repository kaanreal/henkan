{
  appimageTools,
  autoPatchelfHook,
  fetchurl,
  ffmpeg-headless,
  lib,
  makeWrapper,
  stdenv,
  stdenvNoCC,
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

  passthru.cli = stdenvNoCC.mkDerivation {
    pname = "henkan-cli";
    inherit version;
    dontUnpack = true;
    nativeBuildInputs = [
      autoPatchelfHook
      makeWrapper
    ];
    buildInputs = [ stdenv.cc.cc.lib ];
    installPhase = ''
      runHook preInstall
      install -Dm755 ${appimageContents}/usr/bin/henkan-cli "$out/bin/henkan-cli"
      wrapProgram "$out/bin/henkan-cli" --prefix PATH : ${lib.makeBinPath [ ffmpeg-headless ]}
      runHook postInstall
    '';
    meta = meta // {
      description = "Command-line osu!mania and Etterna map converter";
      mainProgram = "henkan-cli";
    };
  };
}
