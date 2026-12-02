{
  config,
  lib,
  options,
  pkgs,
  ...
}:
let
  cfg = config.hardware.m1n1x;
  bootTool = pkgs.callPackage ../pkgs/m1n1x-boot { };
  esp = lib.escapeShellArg cfg.efiMountPoint;

  mountEsp = pkgs.writeShellApplication {
    name = "m1n1x-mount-esp";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.util-linux
      config.systemd.package
    ];
    text = ''
      esp=${esp}
      property=/proc/device-tree/chosen/gravity,efi-system-partition
      uuid=$(tr -d '\000' < "$property")
      if [[ ! $uuid =~ ^[[:xdigit:]]{8}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{12}$ ]]; then
        echo 'Graviton did not provide a valid EFI partition UUID' >&2
        exit 1
      fi
      device=/dev/disk/by-partuuid/''${uuid,,}
      udevadm wait --timeout=120 "$device"
      if ! mountpoint -q "$esp"; then
        mkdir -p "$esp"
        mount -t vfat -o umask=0077,nodev,nosuid,noexec "$device" "$esp"
      fi
      mounted=$(findmnt --mountpoint "$esp" --noheadings --output MAJ:MIN)
      expected=$(lsblk --nodeps --noheadings --output MAJ:MIN "$device")
      if [[ $mounted != "$expected" ]]; then
        echo "$esp is mounted from a different EFI partition" >&2
        exit 1
      fi
    '';
  };
in
{
  config = lib.mkIf cfg.enable {
    hardware.deviceTree = {
      enable = true;
      filter = lib.mkDefault (builtins.baseNameOf cfg.deviceTree);
    };

    system.systemBuilderCommands = ''
      ln -s ${cfg.packages.stage2}/lib/m1n1/m1n1.bin "$out/m1n1.bin"
      dtb=${config.hardware.deviceTree.package}/${cfg.deviceTree}
      if [ ! -f "$dtb" ]; then
        echo "m1n1x: kernel device tree missing at $dtb" >&2
        exit 1
      fi
      ln -s "$dtb" "$out/m1n1.dtb"
    '';

    boot.initrd.systemd = {
      tpm2.enable = lib.mkDefault false;
    }
    # NixOS exposes a boolean here only while it still supports scripted initrd.
    // lib.optionalAttrs ((options.boot.initrd.systemd.enable.type.name or null) == "bool") {
      enable = true;
    };
    boot.initrd.compressor = "gzip";

    environment.systemPackages = [
      bootTool
      (pkgs.callPackage ../pkgs/m1n1x-report { inherit (cfg) efiMountPoint; })
    ];

    systemd.services.m1n1x-esp = {
      description = "Mount the EFI system partition named by Graviton";
      wantedBy = [ "multi-user.target" ];
      after = [ "local-fs.target" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = lib.getExe mountEsp;
      };
    };

    boot.loader.grub.enable = lib.mkDefault false;
    boot.loader.external = {
      enable = true;
      installHook = pkgs.writeShellScript "m1n1x-boot-install" ''
        set -e
        ${lib.getExe mountEsp}
        exec ${lib.getExe bootTool} install "$1" --efi ${esp} --board ${cfg.board} --apply
      '';
    };
  };
}
