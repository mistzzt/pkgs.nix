{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  fetchzip,
  nodejs_24,
  node-gyp,
  python3,
  pkg-config,
  vips,
  ffmpeg-headless,
  makeWrapper,
}: let
  # Header-only; sharp needs it to compile against the system libvips.
  node-addon-api = fetchzip {
    url = "https://registry.npmjs.org/node-addon-api/-/node-addon-api-8.5.0.tgz";
    hash = "sha256-HR6DHo2+if8GVS2j/h3BqhQkHuUFdTGAgRjRMhz2HzQ=";
  };
in
  buildNpmPackage rec {
    pname = "pigallery2";
    version = "3.8.0";

    src = fetchFromGitHub {
      owner = "bpatrik";
      repo = "pigallery2";
      tag = version;
      hash = "sha256-y8Pf+qRL4Rg5pIHvf9sZ6aJRY5jsKPD3BBmMgLY5kR0=";
    };

    npmDepsHash = "sha256-D9ljSd/AWkxX/xHMYUSxBidLtYZqW4pVo4OSgJFA6NU=";

    nodejs = nodejs_24;

    nativeBuildInputs = [node-gyp python3 pkg-config makeWrapper];
    buildInputs = [vips];

    # Install scripts would fetch prebuilt binaries; native modules are rebuilt in preBuild.
    npmRebuildFlags = ["--ignore-scripts"];

    env = {
      SHARP_FORCE_GLOBAL_LIBVIPS = 1;
      npm_config_nodedir = nodejs;
      NG_CLI_ANALYTICS = "false";
      PYTHONDONTWRITEBYTECODE = 1;
    };

    preBuild = ''
      rm -r node_modules/@img/sharp-* node_modules/bcrypt/prebuilds

      mkdir -p $TMPDIR/node-path
      ln -s ${node-addon-api} $TMPDIR/node-path/node-addon-api
      ln -s ${node-gyp}/lib/node_modules/node-gyp $TMPDIR/node-path/node-gyp
      NODE_PATH=$TMPDIR/node-path npm rebuild --foreground-scripts better-sqlite3 bcrypt sharp
    '';

    buildPhase = ''
      runHook preBuild
      npx gulp build-frontend localize-bundles build-backend copy-static
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall

      # prune restores missing optional packages, so drop prebuilt binaries afterwards.
      # bare-* prebuilds are only loaded under the Bare runtime, never under Node.
      npm prune --omit=dev --no-save --offline
      rm -r node_modules/@img/sharp-* node_modules/{ffmpeg,ffprobe}-static node_modules/bare-*/prebuilds
      rm -r node_modules/better-sqlite3/{deps,src,build/Release/obj.target}
      rm -r node_modules/{bcrypt,sharp/src}/build/Release/obj.target

      mkdir -p $out/lib $out/bin
      cp -r release $out/lib/pigallery2
      cp -r node_modules package.json $out/lib/pigallery2/
      makeWrapper ${lib.getExe nodejs} $out/bin/pigallery2 \
        --add-flags $out/lib/pigallery2/src/backend/index.js \
        --set-default NODE_ENV production \
        --set-default FFMPEG_PATH ${lib.getExe' ffmpeg-headless "ffmpeg"} \
        --set-default FFPROBE_PATH ${lib.getExe' ffmpeg-headless "ffprobe"}

      runHook postInstall
    '';

    meta = {
      description = "Fast directory-first photo gallery website optimized for low resource servers";
      homepage = "https://github.com/bpatrik/pigallery2";
      changelog = "https://github.com/bpatrik/pigallery2/releases/tag/${version}";
      license = lib.licenses.mit;
      sourceProvenance = [lib.sourceTypes.fromSource];
      mainProgram = "pigallery2";
      platforms = lib.platforms.linux ++ lib.platforms.darwin;
    };
  }
