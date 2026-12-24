# opencode ships a Bun-compiled single-file binary; macOS code-signing
# enforcement can reject its embedded ad-hoc signature and SIGKILL the exec,
# so re-sign ad-hoc at install time. The upstream package contains only the
# binary, so ripgrep is propagated explicitly.
{ pkgs }:

pkgs.stdenvNoCC.mkDerivation rec {
  pname = "opencode";
  # Held at 2.5.1, the last release before the 2.6.0 web UI rewrite: on 2.6.7
  # the web UI never finishes loading on mobile. Test on a phone before bumping.
  version = "2.5.1";
  src = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@opencode/cli-darwin-arm64/-/cli-darwin-arm64-${version}.tgz";
    hash = "sha256-/sa675IrN84Ob5uLwB+hWnRQkaxMp4DS7d4ZFzBw6kc=";
  };
  sourceRoot = "package";
  propagatedBuildInputs = [ pkgs.ripgrep ];
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin"
    cp bin/opencode "$out/bin/opencode"
    chmod +x "$out/bin/opencode"
    /usr/bin/codesign --force --sign - "$out/bin/opencode"
    runHook postInstall
  '';
}
