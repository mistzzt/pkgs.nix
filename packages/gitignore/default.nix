{
  fetchFromGitHub,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  pname = "gitignore";
  version = "0-unstable-2026-12-11";

  src = fetchFromGitHub {
    owner = "github";
    repo = "gitignore";
    rev = "2dd7806f98e9d52e8568c52afe126c0721f38dcf";
    hash = "sha256-dB8Tuwh1Jw001AKXYhV81IHV2jIK8brpNazR6JU9RBY=";
  };

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cp -r . "$out/"
    runHook postInstall
  '';
}
