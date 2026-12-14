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
    version = "1.6.1-unstable-2026-12-13";

    src = fetchFromGitHub {
      owner = "GravityLinux";
      repo = "bootloader";
      rev = "fb1d12f4cb3105052c784507516f923fa59b0afe";
      fetchSubmodules = true;
      hash = "sha256-JTZT67ybl6wrSfulz4MD4opEfoWxNJb7CTmWl60R+kw=";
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
      # Leave display initialization to Linux.
      "NO_DISPLAY=1"
    ];

    installPhase = ''
      runHook preInstall
      install -Dm644 build/m1n1.bin -t $out/lib/m1n1/
      install -Dm644 LICENSE.* 3rdparty_licenses/LICENSE.* -t $out/share/doc/m1n1/licenses/
      runHook postInstall
    '';

    env = (old.env or { }) // {
      M1N1_VERSION_TAG = "m1n1x-fb1d12f-stage${toString stage}";
    };
  }
)
