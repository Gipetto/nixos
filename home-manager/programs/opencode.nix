# opencode ships a Bun-compiled single-file binary; macOS code-signing
# enforcement can reject its embedded ad-hoc signature and SIGKILL the exec,
# so re-sign ad-hoc at install time. The upstream package contains only the
# binary, so ripgrep is propagated explicitly.
{ pkgs }:

pkgs.stdenvNoCC.mkDerivation rec {
  pname = "opencode";
  version = "2.4.4";
  src = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@opencode/cli-darwin-arm64/-/cli-darwin-arm64-${version}.tgz";
    hash = "sha256-pU4/2IhiwIcS6IDkdMg/DAo/8MNiCcUejEOM+KYGL3k=";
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
