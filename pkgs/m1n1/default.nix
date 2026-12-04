{
  lib,
  m1n1,
  fetchFromGitHub,
  rustPlatform,
  stage ? 2,
}:
assert lib.elem stage [
  1
  2
];
m1n1.overrideAttrs (
  finalAttrs: old: {
    version = "1.6.1-unstable-2026-12-03";

    src = fetchFromGitHub {
      owner = "GravityLinux";
      repo = "bootloader";
      rev = "5b9c348d259ff85ad03949224c8d7dc8d9278989";
      fetchSubmodules = true;
      hash = "sha256-RcXu6kPPcaSn5IJf3HGXfgrtA401+jyKFu7ANrNx3uE=";
    };

    cargoDeps = rustPlatform.fetchCargoVendor {
      inherit (finalAttrs) pname version;
      src = "${finalAttrs.src}/rust";
      sourceRoot = "rust";
      hash = "sha256-7G9aTQEiQ8ocsY0gSoBg9A2cusfqR4a1nhFikpWMXAA=";
    };

    patches = lib.filesystem.listFilesRecursive (./patches + "/stage${toString stage}");

    makeFlags = [
      "ARCH=${m1n1.stdenv.cc.targetPrefix}"
      "RELEASE=1"
      "CHAINLOADING=${if stage == 1 then "1" else "0"}"
      "LOGO=custom"
      # No DCP support for the M4 yet.
      "NO_DISPLAY=1"
    ];

    installPhase = ''
      runHook preInstall
      install -Dm644 build/m1n1.bin -t $out/lib/m1n1/
      install -Dm644 LICENSE.* 3rdparty_licenses/LICENSE.* -t $out/share/doc/m1n1/licenses/
      runHook postInstall
    '';

    env = (old.env or { }) // {
      M1N1_VERSION_TAG = "m1n1x-5b9c348-stage${toString stage}";
    };
  }
)
