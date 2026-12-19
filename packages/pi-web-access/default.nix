{
  buildNpmPackage,
  fetchFromGitHub,
  lib,
}:
buildNpmPackage rec {
  pname = "pi-web-access";
  version = "0.49.0";

  src = fetchFromGitHub {
    owner = "nicobailon";
    repo = pname;
    tag = "v${version}";
    hash = "sha256-9ObBLnQFzfvq/3s27RGeW+VXwaK5x5Sz9wI8ihLWpRw=";
  };

  npmDepsHash = "sha256-mM4IjU8aeIQOyGwvG0T5rhvCFo+XhjQ4tfScnAYZLg4=";
  npmRebuildFlags = ["--ignore-scripts"];

  installPhase = ''
    runHook preInstall
    npm prune --omit=dev --ignore-scripts --offline --no-save
    node scripts/pi-extensions-dist.js dist
    mkdir -p "$out"
    cp -r dist node_modules package.json LICENSE "$out/"
    runHook postInstall
  '';

  meta = {
    description = "Web search and content extraction for Pi";
    homepage = "https://github.com/nicobailon/pi-web-access";
    license = lib.licenses.mit;
  };
}
