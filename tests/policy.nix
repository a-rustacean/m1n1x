{ pkgs, nixos }:
let
  inherit (pkgs) lib;
  cfg = nixos.config;
  kernel = cfg.boot.kernelPackages.kernel;
  params = cfg.boot.kernelParams;
  login = cfg.services.logind.settings.Login;
  sleep = cfg.systemd.sleep.settings.Sleep;
  board = (import ../modules/boards.nix).${cfg.hardware.m1n1x.board};

  rules = {
    "devicetree matches the selected board" =
      cfg.hardware.deviceTree.filter == "${board.soc}-${cfg.hardware.m1n1x.board}.dtb";
    "the Mac mini has both on-board Ethernet drivers" =
      cfg.hardware.m1n1x.board != "j773g"
      || (kernel.config.CONFIG_TIGON3 or "n") == "m" && (kernel.config.CONFIG_AQTION or "n") == "m";
    "kernel is this repository's Gravity source build" = kernel.modDirVersion == "7.3.0-m1n1x";
    "the kernel builds AOP audio and the speaker watchdog" =
      (kernel.config.CONFIG_SND_SOC_APPLE_AOP_AUDIO or "n") == "m"
      && (kernel.config.CONFIG_SND_SOC_APPLE_MACAUDIO or "n") == "m"
      && (kernel.config.CONFIG_SND_SOC_APPLE_SPEAKER_SAFETY or "n") == "m";
    "nvme-apple's delayed flush is off (#167)" = lib.elem "nvme_apple.flush_interval=0" params;
    "kernel parameters do not set init=" = !(lib.any (lib.hasPrefix "init=") params);
    "suspend and hibernate are off" =
      sleep.AllowSuspend == "no"
      && sleep.AllowHibernation == "no"
      && sleep.AllowHybridSleep == "no"
      && sleep.AllowSuspendThenHibernate == "no";
    "closing the lid powers off" =
      !board.laptop
      || (login.HandleLidSwitch == "poweroff" && login.HandleLidSwitchExternalPower == "poweroff");
    "initrd is gzip, as the installer requires" = cfg.boot.initrd.compressor == "gzip";
    "boot.bin is written by m1n1x-boot" =
      cfg.boot.loader.external.enable && !cfg.boot.loader.grub.enable;
    "the internal speaker daemon requires verified tuning and has a PipeWire bridge" =
      cfg.hardware.m1n1x.audio.enable
      && cfg.services.pipewire.enable
      && lib.elem "beatdropd-setup.service" cfg.systemd.services.beatdropd.requires
      && lib.elem "pipewire.service" cfg.systemd.user.services.beatdropd-pipewire.wantedBy;
    "the GPU driver is built" = (kernel.config.CONFIG_DRM_GRAVITY or "n") == "m";
    "experimental memory/fabric voting is off" = lib.elem "apple_pmp_report.cpu_vote=0" params;
    "graphics are on, with m1n1x's Mesa" =
      cfg.hardware.graphics.enable && cfg.hardware.graphics.package == cfg.hardware.m1n1x.packages.mesa;
  };
  failed = lib.attrNames (lib.filterAttrs (_: ok: !ok) rules);
in
pkgs.runCommand "m1n1x-policy" { } (
  if failed == [ ] then
    ''
      cat > $out <<'EOF'
      ${lib.concatMapStrings (r: "ok: ${r}\n") (lib.attrNames rules)}
      EOF
    ''
  else
    throw "m1n1x policy violated:\n${lib.concatMapStrings (r: "  - ${r}\n") failed}"
)
