{
  lib,
  upstream,
}: let
  pin = lib.importJSON ./hashes.json;
in
  if lib.versionAtLeast upstream.version pin.version
  then upstream
  else upstream.override {versionData = pin;}
