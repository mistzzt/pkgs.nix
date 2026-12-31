{
  fetchFromGitHub,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  pname = "gitignore";
  version = "0-unstable-2026-12-31";

  src = fetchFromGitHub {
    owner = "github";
    repo = "gitignore";
    rev = "69439cbd0a51cfc2078162a8179bcfba68ceeb42";
    hash = "sha256-v67fvLmX2MDv3PoPEWPiI9Yctt5J4daxPxffFhTq6oY=";
  };

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cp -r . "$out/"
    runHook postInstall
  '';
}
