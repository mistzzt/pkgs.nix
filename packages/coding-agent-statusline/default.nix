{
  writeShellApplication,
  coreutils,
  git,
  jq,
}:
writeShellApplication {
  name = "coding-agent-statusline";

  runtimeInputs = [
    coreutils
    git
    jq
  ];

  text = builtins.readFile ./statusline.sh;
}
