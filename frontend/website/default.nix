{
  lib,
  stdenv,
  bun,
  nodejs,
  makeWrapper,

  turnUsername ? "user",
  turnPassword ? "pass",
  gitHash,
}:

let
  depsSrc = lib.fileset.toSource {
    root = ../..;
    fileset = lib.fileset.unions [
      ../../package.json
      ./package.json
      ../../bun.lock
    ];
  };

  appSrc = lib.fileset.toSource {
    root = ../..;
    fileset = lib.fileset.unions [
      ../../package.json
      ../../bun.lock
      ./package.json
      ./src
      ./static
      ./vite.config.ts
      ./tsconfig.json
    ];
  };

  nodeModules = stdenv.mkDerivation {
    pname = "devinlittle-website";
    version = "0.0.1";
    src = depsSrc;

    nativeBuildInputs = [
      bun
      makeWrapper
    ];
    dontConfigure = true;
    dontPatchShebangs = true;

    buildPhase = ''
      export HOME=$TMPDIR
      bun install --frozen-lockfile --no-progress
    '';

    installPhase = ''
      mkdir -p $out
      cp -a node_modules $out/
      if [ -d frontend/website/node_modules ]; then
        mkdir -p $out/frontend/website
        cp -a frontend/website/node_modules $out/frontend/website/
      fi
    '';

    outputHashMode = "recursive";
    outputHashAlgo = "sha256";
    outputHash = "sha256-8M1DgvjSPMm4XZ9Ic8N5TMK+XMWSPof42VPpZCcvkAU=";
  };
in
stdenv.mkDerivation {
  pname = "devinlittle-website";
  version = "0.0.1";
  src = appSrc;

  nativeBuildInputs = [
    bun
    nodejs
  ];

  GIT_HASH = gitHash;
  PUBLIC_TURN_USERNAME = turnUsername;
  PUBLIC_TURN_PASSWORD = turnPassword;

  buildPhase = ''
    export HOME=$TMPDIR
    export LD_LIBRARY_PATH="${lib.makeLibraryPath [ stdenv.cc.cc.lib ]}:$LD_LIBRARY_PATH"

    cp -a ${nodeModules}/node_modules ./
    chmod -R +w node_modules

    if [ -d ${nodeModules}/frontend/website/node_modules ]; then
      mkdir -p frontend/website
      cp -a ${nodeModules}/frontend/website/node_modules ./frontend/website/
      chmod -R +w frontend/website/node_modules
    fi

    patchShebangs --build node_modules frontend/website/node_modules

    pushd frontend/website
    bun --bun run prepare
    bun --bun ./node_modules/.bin/vite build
    popd
  '';

  installPhase = ''
    mkdir -p $out/bin
    cp frontend/website/build/devinlittle-net $out/bin/
    cp frontend/website/build/devinlittle-net.map $out/bin/
  '';

  dontStrip = true;
}
