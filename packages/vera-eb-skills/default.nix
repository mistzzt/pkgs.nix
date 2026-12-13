{
  fetchFromGitHub,
  lib,
  runCommand,
  unzip,
  selectedSkills ? null,
}: let
  data = builtins.fromJSON (builtins.readFile ./hashes.json);
  src = fetchFromGitHub {
    owner = "VeraSuperHub";
    repo = "vera-eb-suite";
    rev = data.rev;
    hash = data.hash;
  };
  # Upstream ships skills only inside zipped `.plugin` bundles.
  skills = runCommand "vera-eb-skills-unpacked" {nativeBuildInputs = [unzip];} ''
    for p in ${src}/*.plugin; do
      unzip -q "$p" 'skills/*' -d unpacked
    done
    cp -r unpacked/skills $out
  '';
  script =
    if selectedSkills == null
    then "cp -r ${skills} $out"
    else ''
      mkdir -p $out
      ${lib.concatMapStringsSep "\n" (s: "cp -r ${skills}/${s} $out/${s}") selectedSkills}
    '';
in
  runCommand "vera-eb-skills" {} script
