{
  lib,
  fetchFromGitHub,
  linuxKernel,
  llvmPackages_21,
  buildPackages,
  # Needs /var/cache/ccache in nix.settings.extra-sandbox-paths.
  useCcache ? false,
  kernelPatches ? [ ],
  randstructSeed ? "",
  features ? { },
  # Shared T8132 configuration generated from config/.
  configfile ? ./t8132.config,
}:
(linuxKernel.manualConfig {
  inherit randstructSeed features configfile;
  version = "7.3.0";
  # Must match CONFIG_LOCALVERSION.
  modDirVersion = "7.3.0-m1n1x";

  # Source for Gravity's stable 7.3.0-538.gravity package.
  src = fetchFromGitHub {
    owner = "GravityLinux";
    repo = "linux";
    rev = "a00279d75c4448318965d13a3e123a81f4651698";
    hash = "sha256-6FOEWUN37D0J80Y8w6jCho3oYpQKyrhJ/+Gu/BhJpXQ=";
  };

  # Shared T8132 support and board-local J713/J773G enablement.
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
