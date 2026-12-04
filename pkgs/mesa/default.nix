# Gravity Vulkan and Zink OpenGL for the M4 GPU, with software fallbacks.
{
  lib,
  mesa,
  fetchFromGitHub,
  fetchCrate,
  runCommand,
}:

let
  rev = "e12bd5c6c3b6627b4f6d72cbb0f89e6466f9acf2";

  # The Rust crates meson would download, from this tree's own wraps.
  # Regenerate with update-wraps.py when moving rev.
  packageCache = runCommand "mesa-rust-package-cache" { } (
    ''
      mkdir -p $out
    ''
    + lib.concatMapStrings (
      dep:
      let
        crate = fetchCrate {
          inherit (dep) pname version hash;
          unpack = false;
        };
      in
      ''
        ln -s ${crate} $out/${dep.pname}-${dep.version}.tar.gz
      ''
    ) (lib.importJSON ./wraps.json)
  );

  # nixpkgs builds every driver, so it enables these; without the drivers
  # they need, they are pointless or fail to configure.
  options = {
    # VA-API video: no driver built here has a video engine.
    gallium-va = "disabled";
    # These follow the d3d12 driver, for WSL.
    gallium-d3d12-video = "disabled";
    gallium-d3d12-graphics = "disabled";
    # TensorFlow Lite delegate for the NPU drivers.
    teflon = "false";
    # Ray tracing for Intel's Vulkan driver.
    intel-rt = "disabled";
    # Install the asahi tools only; panfrost's need its driver.
    tools = "asahi";
  };

  optionOf = flag: builtins.unsafeDiscardStringContext (lib.head (lib.splitString "=" flag));
  overridden = flag: lib.elem (optionOf flag) (map (name: "-D${name}") (lib.attrNames options));
in
(mesa.override {
  galliumDrivers = [
    "asahi"
    "llvmpipe"
    "zink"
  ];
  vulkanDrivers = [
    "gravity"
    "swrast"
  ];
  vulkanLayers = [
    "device-select"
    "overlay"
    "screenshot"
    "vram-report-limit"
  ];
}).overrideAttrs
  (old: {
    version = "26.3.1-unstable-2026-11-29";

    src = fetchFromGitHub {
      owner = "GravityLinux";
      repo = "mesa";
      inherit rev;
      hash = "sha256-eqbqigh7MVJpiDLEgQzjdRk7IStKMKW986zr3ftrBb4=";
    };

    # nixpkgs' opencl.patch, rebased: find clang's libraries where nixpkgs
    # keeps them, and leave the OpenCL ICD file to the package.
    patches = [ ./opencl.patch ];

    env = old.env // {
      MESON_PACKAGE_CACHE_DIR = packageCache;
    };

    mesonFlags =
      lib.filter (flag: !overridden flag) old.mesonFlags
      ++ lib.mapAttrsToList (name: value: "-D${name}=${value}") options;

    # spirv2dxil comes with the d3d12 drivers, so its output stays empty.
    postInstall = old.postInstall + ''
      mkdir -p $spirv2dxil
    '';

    meta = old.meta // {
      homepage = "https://github.com/GravityLinux/mesa";
      changelog = null;
      platforms = [ "aarch64-linux" ];
    };
  })
