{
  lib,
  fetchzip,
  linuxKernel,
  llvmPackages_21,
  buildPackages,
  # Needs /var/cache/ccache in nix.settings.extra-sandbox-paths.
  useCcache ? false,
  kernelPatches ? [ ],
  randstructSeed ? "",
  features ? { },
  # Shared M4-family configuration generated from config/.
  configfile ? ./t8132.config,
}:
(linuxKernel.manualConfig {
  inherit randstructSeed features configfile;
  version = "7.3.0";
  # Must match CONFIG_LOCALVERSION.
  modDirVersion = "7.3.0-m1n1x";

  # Source for Gravity's stable 7.3.0-539.gravity package.
  src = fetchzip {
    url = "https://codeload.github.com/GravityLinux/linux/tar.gz/1f0456152eb5c87018fbd26b6f1b7773d5dfb6ef";
    extension = "tar.gz";
    hash = "sha256-X3K5C1EnhLzRfUFE2FGLxIzcNhGhwmzyuQWw6YuBp9I=";
  };

  # Shared M4 platform support and direct Graviton handoff.
  kernelPatches =
    map (name: {
      inherit name;
      patch = ./patches + "/${name}";
    }) (lib.attrNames (builtins.readDir ./patches))
    ++ kernelPatches;

  allowImportFromDerivation = true;

  stdenv = llvmPackages_21.stdenv;
  extraMakeFlags = [
    "LLVM=1"
    # From 7.3, LLVM=1 links host tools with lld; nixpkgs' host compiler is GCC.
    "HOSTLDFLAGS=-fuse-ld=bfd"
  ]
  # Overrides the unwrapped clang the kernel build sets.
  ++ lib.optional useCcache "CC=${lib.getExe buildPackages.ccache} ${lib.getExe llvmPackages_21.stdenv.cc.cc}";

  extraMeta.platforms = [ "aarch64-linux" ];
}).overrideAttrs
  (
    old:
    {
      # m1n1 boots Image.gz.
      buildFlags = map (flag: if flag == "Image" then "Image.gz" else flag) old.buildFlags;
      # Keep the module and device-tree targets provided by Nixpkgs.
      installTargets = map (
        target: if target == "install" then "zinstall" else target
      ) old.installTargets;
    }
    // lib.optionalAttrs useCcache {
      # Structured attributes export only env.
      env = (old.env or { }) // {
        CCACHE_DIR = "/var/cache/ccache";
        CCACHE_UMASK = "007";
        CCACHE_SLOPPINESS = "include_file_mtime,include_file_ctime,time_macros";
      };
    }
  )
