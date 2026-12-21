{
  buildNpmPackage,
  fetchFromGitHub,
  lib,
}:
buildNpmPackage rec {
  pname = "pi-subagents";
  version = "0.91.0";

  src = fetchFromGitHub {
    owner = "nicobailon";
    repo = pname;
    tag = "v${version}";
    hash = "sha256-OuqiWwfX6fuO5z1Bfimtv2mIvp8nAeCdeSPVGcCB+UE=";
  };

  npmDepsHash = "sha256-2AYwgVIxZsdepjhjYa1k+B+MShkohgt2fMDRpcRmqtk=";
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
