{ pkgs, lib, ... }:

let
  version = "0.5.19";
  server = pkgs.fetchurl {
    url = "https://github.com/ovis-sh/ovis/releases/download/v${version}/ovis-server-darwin-arm64";
    hash = "sha256-jzrEndlGSN/LRnbwugDSpmpLc2phLykem99gTAUHE4E=";
  };
  dist = pkgs.fetchurl {
    url = "https://github.com/ovis-sh/ovis/releases/download/v${version}/ovis-dist.tar.gz";
    hash = "sha256-SZofKiSNyK9loSLbBZXH8dwZCbWRAg2jG/mavjL9sOY=";
  };
  ptySidecar = pkgs.fetchurl {
    url = "https://github.com/ovis-sh/ovis/releases/download/v${version}/ovis-pty-sidecar-darwin-universal";
    hash = "sha256-HCNQZbmNYOhQu2F43356Qodu5rXTYY2RIpTzU9W5ywc=";
  };
  ovisFiles = pkgs.stdenvNoCC.mkDerivation {
    pname = "ovis-files";
    inherit version;
    dontUnpack = true;
    nativeBuildInputs = [ pkgs.gnutar ];
    installPhase = ''
      runHook preInstall
      install -Dm755 ${server} "$out/libexec/ovis-server"
      install -Dm755 ${ptySidecar} "$out/libexec/ovis-pty-sidecar"
      mkdir -p "$out/share/ovis/dist"
      tar -xzf ${dist} -C "$out/share/ovis/dist" --no-same-owner
      test -f "$out/share/ovis/dist/index.html"
      runHook postInstall
    '';
  };
  ovisCommand = pkgs.writeShellScriptBin "ovis" ''
    export HOST="''${HOST:-127.0.0.1}"
    export PORT=7317
    export HERDR_SOCKET="''${HERDR_SOCKET:-$HOME/.config/herdr/herdr.sock}"
    export OVIS_ASSETS="${ovisFiles}/share/ovis"
    export OVIS_PTY_SIDECAR_BIN="${ovisFiles}/libexec/ovis-pty-sidecar"
    exec "${ovisFiles}/libexec/ovis-server" serve "$@"
  '';
in
lib.mkIf (pkgs.stdenv.hostPlatform.isDarwin && pkgs.stdenv.hostPlatform.isAarch64) {
  home.packages = [ ovisCommand ];
  home.file.".local/bin/ovis".source = "${ovisCommand}/bin/ovis";
}
