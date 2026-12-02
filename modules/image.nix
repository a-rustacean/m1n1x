{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware.m1n1x;
in
{
  options.hardware.m1n1x.image = {
    enable = lib.mkEnableOption "the m1n1x ext4 image and macOS dual-boot installer kit";

    macOSModel = lib.mkOption {
      type = lib.types.nullOr (lib.types.strMatching "Mac[A-Za-z]*[0-9]+,[0-9]+");
      default =
        {
          j773g = "Mac16,10";
          j713 = "Mac16,12";
        }
        .${cfg.board} or null;
      defaultText = lib.literalMD "The model identifier for the selected board, when known.";
      description = "Model identifier checked by the macOS installer launcher.";
    };
    rootUuid = lib.mkOption {
      type = lib.types.strMatching "[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}";
      default =
        if cfg.board == "j713" then
          "d751a464-d121-4ee8-a349-a7bce404c37e"
        else
          "cf886ce6-9743-4396-a1ef-2a67f52ab45d";
      defaultText = lib.literalMD "A built-in UUID for each documented board.";
      description = "Filesystem UUID of the root image; NixOS mounts the root by it.";
    };
    label = lib.mkOption {
      type = lib.types.str;
      default = "m1n1x";
      description = "Filesystem label of the root image.";
    };
  };

  config = lib.mkIf (cfg.enable && cfg.image.enable) {
    system.build = {
      installer-kit = pkgs.callPackage ../pkgs/kit {
        inherit config;
        installer = pkgs.callPackage ../pkgs/installer { m1n1Stage1 = cfg.packages.stage1; };
      };
      m1n1xInstallerKit = config.system.build.installer-kit;
    };

    assertions = [
      {
        assertion =
          config.fileSystems."/".device == "/dev/disk/by-uuid/${cfg.image.rootUuid}"
          && config.fileSystems."/".fsType == "ext4";
        message = "The m1n1x installer kit requires an ext4 root filesystem using hardware.m1n1x.image.rootUuid.";
      }
    ];

    fileSystems."/" = lib.mkDefault {
      device = "/dev/disk/by-uuid/${cfg.image.rootUuid}";
      fsType = "ext4";
      autoResize = true;
    };

    # Grow before initrd activation fills the image's 16 MiB of free space.
    boot.initrd.systemd = {
      additionalUpstreamUnits = [ "systemd-growfs@.service" ];
      storePaths = [ "${config.boot.initrd.systemd.package}/lib/systemd/systemd-growfs" ];
    };

    # As nixpkgs' SD-card images.
    boot.postBootCommands = ''
      if [ -f /nix-path-registration ]; then
        set -euo pipefail
        ${config.nix.package.out}/bin/nix-store --load-db < /nix-path-registration
        touch /etc/NIXOS
        ${config.nix.package.out}/bin/nix-env -p /nix/var/nix/profiles/system --set /run/current-system
        rm -f /nix-path-registration
      fi
    '';
  };
}
