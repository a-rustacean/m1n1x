{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware.m1n1x;
  boards = import ./boards.nix;
  inherit (lib)
    mkDefault
    mkEnableOption
    mkOption
    types
    ;

  buildPkgs =
    if cfg.buildSystem == pkgs.stdenv.buildPlatform.system then
      pkgs
    else
      import pkgs.path {
        localSystem = cfg.buildSystem;
        crossSystem = "aarch64-linux";
      };

  packageOption =
    description: default:
    mkOption {
      inherit default description;
      type = types.package;
      defaultText = lib.literalMD "The build supplied by this flake.";
    };
in
{
  imports = [
    ./kernel.nix
    ./boot.nix
    ./firmware.nix
    ./graphics.nix
    ./audio.nix
    ./power.nix
    ./image.nix
  ];

  options.hardware.m1n1x = {
    enable = mkEnableOption "bare-metal NixOS with Graviton/m1n1" // {
      default = true;
    };

    board = mkOption {
      type = types.strMatching "[a-z][a-z0-9]*";
      default = "j773g";
      example = "j713";
      description = "Apple board identifier used in the root devicetree compatible string.";
    };

    soc = mkOption {
      type = types.strMatching "t[0-9]+";
      default = boards.${cfg.board}.soc or "t8132";
      defaultText = lib.literalMD "The selected board's SoC, or `t8132`.";
      description = "Apple SoC identifier used to derive the devicetree filename.";
    };

    deviceTree = mkOption {
      type = types.strMatching "apple/[a-z0-9_-]+[.]dtb";
      default = "apple/${cfg.soc}-${cfg.board}.dtb";
      defaultText = lib.literalExpression ''"apple/${config.hardware.m1n1x.soc}-${config.hardware.m1n1x.board}.dtb"'';
      description = "Path to the board devicetree relative to the kernel's DTB directory.";
    };

    efiMountPoint = mkOption {
      type = types.strMatching "/[^/].*";
      default = "/boot/efi";
      description = "Mount point for the EFI system partition holding m1n1/boot.bin.";
    };

    wifiRegion = mkOption {
      type = types.nullOr (types.strMatching "[A-Z]{2}");
      default = null;
      example = "IN";
      description = "ISO 3166-1 alpha-2 country code for Wi-Fi regulatory rules.";
    };

    buildSystem = mkOption {
      type = types.enum [
        "aarch64-linux"
        "x86_64-linux"
      ];
      default = pkgs.stdenv.buildPlatform.system;
      defaultText = lib.literalExpression "pkgs.stdenv.buildPlatform.system";
      description = "Linux system that builds the kernel and Graviton stages.";
    };

    packages = {
      kernel = packageOption "Linux kernel with board support." (
        buildPkgs.callPackage ../pkgs/linux {
          inherit (config.boot) kernelPatches;
        }
      );
      stage1 = packageOption "Graviton/m1n1 stage 1 for initial installation." (
        buildPkgs.callPackage ../pkgs/m1n1 { stage = 1; }
      );
      stage2 = packageOption "Graviton/m1n1 stage 2 that loads the NixOS generation." (
        buildPkgs.callPackage ../pkgs/m1n1 { stage = 2; }
      );
      mesa = packageOption "Mesa with Apple Silicon GPU support." (pkgs.callPackage ../pkgs/mesa { });
      beatdropd = packageOption "Gravity's Apple Silicon speaker protection and audio bridge." (
        pkgs.callPackage ../pkgs/beatdropd { }
      );
    };
  };

  config = lib.mkIf cfg.enable {
    nixpkgs.hostPlatform = mkDefault "aarch64-linux";
    assertions = [
      {
        assertion = pkgs.stdenv.hostPlatform.system == "aarch64-linux";
        message = "m1n1x requires an aarch64-linux NixOS host platform.";
      }
    ];
  };
}
