{
  lib,
  buildGoModule,
  fetchFromGitHub,
  versionCheckHook,
}:
buildGoModule rec {
  pname = "agy-auth";
  version = "0.5.5";

  src = fetchFromGitHub {
    owner = "fikrilal";
    repo = "agy-auth";
    tag = "v${version}";
    hash = "sha256-IZ0mpPYEGj6SfKkrOJX2ylBUWo3J9Cb3wJ3vYuSIV8Y=";
  };

  vendorHash = "sha256-VIVAnuLwsd+HvG1wpNT716Zeea7qCtzDKnr5blvVyzs=";

  subPackages = ["cmd/agy-auth"];

  ldflags = [
    "-s"
    "-w"
    "-X github.com/fikrilal/agy-auth/internal/cli.Version=${version}"
  ];

  doInstallCheck = true;
  nativeInstallCheckInputs = [versionCheckHook];
  versionCheckKeepEnvironment = ["HOME"];
  preInstallCheck = ''
    export HOME="$TMPDIR"
  '';

  meta = {
    description = "Multi-account switcher for Google Antigravity CLI and Desktop (agy)";
    homepage = "https://github.com/fikrilal/agy-auth";
    changelog = "https://github.com/fikrilal/agy-auth/releases/tag/v${version}";
    license = lib.licenses.mit;
    sourceProvenance = [lib.sourceTypes.fromSource];
    mainProgram = "agy-auth";
    platforms = lib.platforms.unix;
  };
}
