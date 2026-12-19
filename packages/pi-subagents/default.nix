{
  buildNpmPackage,
  fetchFromGitHub,
  lib,
}:
buildNpmPackage rec {
  pname = "pi-subagents";
  version = "0.90.0";

  src = fetchFromGitHub {
    owner = "nicobailon";
    repo = pname;
    tag = "v${version}";
    hash = "sha256-I8vK89gZ2o6nTL3N0vvE2/BHJVGJMS4m/VspBlsGYvE=";
  };

  npmDepsHash = "sha256-qtYTJJ+BN715N9tzLOOPyAM5wymO0jfbVPi0HtRNkZo=";
  npmBuildScript = "build:pkg";
  npmRebuildFlags = ["--ignore-scripts"];

  installPhase = ''
    runHook preInstall
    npm prune --omit=dev --ignore-scripts --offline --no-save
    cp -r dist-pkg "$out"
    cp -r node_modules "$out/"
    runHook postInstall
  '';

  meta = {
    description = "Subagent delegation and workflows for Pi";
    homepage = "https://github.com/nicobailon/pi-subagents";
    license = lib.licenses.mit;
  };
}
