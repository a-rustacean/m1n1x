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
  config = lib.mkIf cfg.enable {
    boot.kernelPackages = lib.mkDefault (pkgs.linuxPackagesFor cfg.packages.kernel);
    boot.kernelParams = [
      "panic=0"
      "console=tty0"
      "fbcon=nodefer"
      "log_buf_len=1M"
      # Otherwise an automount on /boot hides the m1n1x-esp mount.
      "systemd.gpt_auto=0"
      "rd.systemd.gpt_auto=0"
      # Delayed flushes crash the storage coprocessor on some units
      # (Omarchy-M4-Native #167).
      "nvme_apple.flush_interval=0"
    ];
    boot.consoleLogLevel = lib.mkDefault 4;
    system.boot.loader.kernelFile = "Image.gz";

    boot.initrd.includeDefaultModules = lib.mkDefault false;
    boot.initrd.availableKernelModules = [ "nvme-apple" ];
  };
}
