{
  aiodns,
  aiohttp,
  buildPythonPackage,
  certifi,
  fetchFromGitHub,
  hatchling,
  pycryptodome,
}:
buildPythonPackage rec {
  pname = "wyzeapy";
  version = "0.10.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "SecKatie";
    repo = "wyzeapy";
    tag = "v${version}";
    hash = "sha256-+pW9HiFnMOpLghe9fXWetHtITdQttbYKFasazCv56dY=";
  };

  build-system = [hatchling];

  dependencies = [
    aiohttp
    aiodns
    certifi
    pycryptodome
  ];

  doCheck = false;
}
