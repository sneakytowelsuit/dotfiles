# Blood, a pre-alpha systems language (https://blood-lang.org), packaged from
# upstream's prebuilt Linux tarball.
#
# It isn't in nixpkgs, and the compiler is written in Blood, so building it from
# source would need a Blood binary anyway. As with herdr-app, autoPatchelfHook
# points the prebuilt binaries at libraries in the Nix store.
#
# To update: releases come almost daily. Change `version`, then take the
# linux-x86_64 line of SHA256SUMS.txt from
# https://github.com/anomalyco/blood/releases and convert it with
#   nix hash convert --hash-algo sha256 --to sri <hex>
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  clang,
  lld,
}:

let
  # Blood refuses a dependency's C code if it includes headers from outside the
  # package or known system folders, and it doesn't know /nix/store
  # (https://github.com/anomalyco/blood/issues/1775). It does accept headers
  # that sit inside clang's own folder, so give it a clang with copies of the
  # libc and compiler headers there. Approach from github.com/grisetio/blood-nix.
  # Drop this and use plain `clang` once that issue is fixed.
  bloodClang = clang.override (previous: {
    extraBuildCommands = previous.extraBuildCommands + ''
      mkdir $out/lib
      ln -s ${lib.getLib clang.cc}/lib/clang $out/lib/clang
      cp -rL --no-preserve=mode ${lib.getDev clang.libc}/include $out/include
      substituteInPlace $out/nix-support/libc-cflags \
        --replace-fail ${lib.getDev clang.libc}/include $out/include
    '';
  });
in
stdenv.mkDerivation (finalAttrs: {
  pname = "blood";
  version = "0.0.27";

  src = fetchurl {
    url = "https://github.com/anomalyco/blood/releases/download/v${finalAttrs.version}/blood-${finalAttrs.version}-linux-x86_64.tar.gz";
    hash = "sha256-z47YQkt6a/KEJcNGS6n01MAFvQo8QkoU32Euzg4oh4o=";
  };
  sourceRoot = "."; # the tarball has no top-level folder

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];
  buildInputs = [ stdenv.cc.cc.lib ];

  # std-store is sealed against these exact files, so leave them alone otherwise.
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    # blood finds blood-dev, std-store and share next to itself: keep them together.
    mkdir -p $out/lib/blood $out/bin
    cp -r blood blood-dev share std-store $out/lib/blood/

    # It calls clang to link, and wasm-ld for WebAssembly. A project can pin a
    # compiler version, which blood would download into ~/.blood, but those
    # unpatched binaries don't run on NixOS: "local" makes it ignore the pin.
    makeWrapper $out/lib/blood/blood $out/bin/blood \
      --prefix PATH : ${
        lib.makeBinPath [
          bloodClang
          lld
        ]
      } \
      --set-default BLOOD_TOOLCHAIN local

    runHook postInstall
  '';

  meta = {
    description = "Pre-alpha systems language with ownership checking and fast incremental builds";
    homepage = "https://blood-lang.org";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "blood";
  };
})
