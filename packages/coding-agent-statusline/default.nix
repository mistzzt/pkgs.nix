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

  derivationArgs.postCheck = ''
    mkdir -p "$out/share/pi/extensions"
    substitute ${./pi.ts} "$out/share/pi/extensions/coding-agent-statusline.ts" \
      --replace-fail '@statusline@' "$target"
  '';
}
