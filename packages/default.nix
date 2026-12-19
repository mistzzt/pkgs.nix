{
  pkgs,
  llm-agents,
}: rec {
  agy-auth = pkgs.callPackage ./agy-auth {};
  anthropic-skills = pkgs.callPackage ./anthropic-skills {};
  cliproxyapi = pkgs.callPackage ./cliproxyapi {};
  cli-proxy-api-management-center = pkgs.callPackage ./cli-proxy-api-management-center {};
  codex = pkgs.callPackage ./codex {upstream = llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex;};
  codex-plugin-cc = pkgs.callPackage ./codex-plugin-cc {};
  coding-agent-statusline = pkgs.callPackage ./coding-agent-statusline {};
  extract-keyframes = pkgs.callPackage ./extract-keyframes {};
  gitignore = pkgs.callPackage ./gitignore {};
  ha-wyzeapi = pkgs.callPackage ./ha-wyzeapi {};
  herdr-head = pkgs.callPackage ./herdr-head {};
  onscripter-yuri = pkgs.callPackage ./onscripter-yuri {};
  pdfcropmargins = pkgs.callPackage ./pdfcropmargins {popplerUtils = pkgs.poppler-utils;};
  pigallery2 = pkgs.callPackage ./pigallery2 {};
  personal-skills = pkgs.callPackage ./personal-skills {};
  pi-subagents = pkgs.callPackage ./pi-subagents {};
  pi-web-access = pkgs.callPackage ./pi-web-access {};
  scripts = pkgs.callPackage ./scripts {};
  simple-english-skills = pkgs.callPackage ./simple-english-skills {};
  superpowers-skills = pkgs.callPackage ./superpowers-skills {};
  vera-eb-skills = pkgs.callPackage ./vera-eb-skills {};
  wyzeapy = pkgs.python3Packages.callPackage ./wyzeapy {};
}
