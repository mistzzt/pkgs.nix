{
  fetchFromGitHub,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  pname = "gitignore";
  version = "0-unstable-2026-12-04";

  src = fetchFromGitHub {
    owner = "github";
    repo = "gitignore";
    rev = "34e7fdd2349595fbbdfa2fb4958a1bd2fb0d9303";
    hash = "sha256-Brevg7Pvi1Rk5HIIVK78YRe7bFSDGsQBp4gIcYuP90k=";
  };

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cp -r . "$out/"
    runHook postInstall
  '';
}
