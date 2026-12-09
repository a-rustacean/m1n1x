{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware.m1n1x;
  boards = import ./boards.nix;
  pipewire = config.services.pipewire;
  bluetooth = config.hardware.bluetooth;
  bluez = pkgs.bluez;
  bluezWithA2dpFix = bluez.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''

      a2dpPatch=${../pkgs/bluez/0001-a2dp-fix-loading-of-remote-sep-from-cache.patch}
      if ! patch -p1 --reverse --force --dry-run < "$a2dpPatch" >/dev/null 2>&1; then
        patch -p1 --forward < "$a2dpPatch"
      fi
    '';
  });
  beatdropd = cfg.packages.beatdropd;
  daemon = lib.getExe beatdropd;
  extractor = lib.getExe' beatdropd "gravity-beatdrop-extract";
  tuningDirectory = "/var/lib/beatdropd-config";
  firmwareArchive = lib.escapeShellArg "${cfg.efiMountPoint}/gravity/all_firmware.tar.gz";
  acousticId = "/proc/device-tree/chosen/apple,acoustic-id";
  audioSocket = "/run/beatdropd/audio.sock";
  alsaUcm = pkgs.symlinkJoin {
    name = "m1n1x-alsa-ucm";
    paths = [
      beatdropd
      pkgs.alsa-ucm-conf
    ];
  };
  alsaEnvironment.ALSA_CONFIG_UCM2 = lib.mkDefault "${alsaUcm}/share/alsa/ucm2";

  bridge = {
    description = "Gravity PipeWire bridge for protected internal speakers";
    wantedBy = [ "pipewire.service" ];
    after = [
      "pipewire.service"
      "wireplumber.service"
    ];
    bindsTo = [ "pipewire.service" ];
    partOf = [ "pipewire.service" ];
    unitConfig.ConditionPathExists = acousticId;
    serviceConfig = {
      ExecStart = "${daemon} --pipewire-sink --audio-socket ${audioSocket}";
      Restart = "on-failure";
      RestartSec = 1;
    };
  };
in
{
  options.hardware.m1n1x.audio.enable = lib.mkEnableOption "the Gravity audio stack" // {
    default = builtins.hasAttr cfg.board boards;
    defaultText = lib.literalMD "Enabled for boards shipped by m1n1x.";
  };

  config = lib.mkIf (cfg.enable && cfg.audio.enable) {
    # BlueZ 5.88 includes the upstream A2DP endpoint-cache fix.
    hardware.bluetooth.package = lib.mkIf (
      bluetooth.enable && lib.versions.majorMinor (lib.getVersion bluez) == "5.87"
    ) (lib.mkDefault bluezWithA2dpFix);

    security.rtkit.enable = lib.mkDefault true;
    services.pipewire = {
      enable = lib.mkDefault true;
      alsa.enable = lib.mkDefault true;
      pulse.enable = lib.mkDefault true;
      wireplumber.configPackages = [ beatdropd ];
    };
    environment.systemPackages = [ beatdropd ];
    environment.sessionVariables = alsaEnvironment;
    services.udev.packages = [ beatdropd ];
    users.users.beatdropd = {
      isSystemUser = true;
      group = "audio";
    };

    # Run after boot starts so an offline machine can retry without holding up login.
    systemd.timers.beatdropd-setup = {
      wantedBy = [ "timers.target" ];
      timerConfig.OnBootSec = "10s";
    };
    systemd.services.beatdropd-setup = {
      description = "Extract and verify Apple speaker tuning for this Mac";
      wants = [ "m1n1x-esp.service" ];
      after = [
        "m1n1x-esp.service"
        "network.target"
      ];
      unitConfig = {
        ConditionPathExists = acousticId;
        StartLimitIntervalSec = 0;
      };
      script = ''
        verify_tuning() {
          ${daemon} --config-dir "$1" --verify
        }
        if verify_tuning ${tuningDirectory}; then exit 0; fi

        read -r a b c d < <(od -An -tu1 -N4 ${acousticId})
        [ -n "$d" ]
        aid=$(( (a << 24) | (b << 16) | (c << 8) | d ))
        stage=$(mktemp -d "${tuningDirectory}/.stage.XXXXXX")
        trap 'rm -rf -- "$stage"' EXIT
        trap 'exit 1' HUP INT TERM

        if ! { [ -f ${firmwareArchive} ] &&
          ${extractor} --output-dir "$stage" --all-firmware ${firmwareArchive} &&
          verify_tuning "$stage"; }; then
          rm -f -- "$stage"/*.json
          ${extractor} --output-dir "$stage" --fetch-apple
          verify_tuning "$stage"
        fi

        rm -f -- ${tuningDirectory}/AID"$aid".json ${tuningDirectory}/AID"$aid"_spk*.json \
          ${tuningDirectory}/AID"$aid"-*.json
        for config_file in "$stage"/AID"$aid".json "$stage"/AID"$aid"_spk*.json "$stage"/AID"$aid"-*.json; do
          [ -f "$config_file" ] || continue
          chmod 0644 "$config_file"
          mv -fT -- "$config_file" ${tuningDirectory}/"$(basename "$config_file")"
        done
        verify_tuning ${tuningDirectory}
      '';
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        StateDirectory = "beatdropd-config";
        StateDirectoryMode = "0755";
        ExecStartPost = "${lib.getExe' config.systemd.package "systemctl"} --no-block start beatdropd.service";
        Restart = "on-failure";
        RestartSec = "60s";
        TimeoutStartSec = "5min";
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectSystem = "strict";
        ProtectHome = true;
      };
    };

    systemd.services.beatdropd = {
      description = "Gravity speaker protection and acoustic DSP";
      requires = [ "beatdropd-setup.service" ];
      after = [
        "beatdropd-setup.service"
        "sound.target"
      ];
      unitConfig.ConditionPathExists = acousticId;
      serviceConfig = {
        User = "beatdropd";
        Group = "audio";
        RuntimeDirectory = "beatdropd";
        RuntimeDirectoryMode = "0755";
        StateDirectory = "beatdropd";
        StateDirectoryMode = "0750";
        ExecStart = "${daemon} --config-dir ${tuningDirectory} --state-file /var/lib/beatdropd/thermal_state.json --audio-socket ${audioSocket} --control-socket /run/beatdropd/control.sock";
        Restart = "on-failure";
        RestartSec = 5;
        TimeoutStopSec = 5;
        CPUSchedulingPolicy = "fifo";
        CPUSchedulingPriority = 70;
        LimitMEMLOCK = "infinity";
        LimitRTPRIO = 95;
        OOMScoreAdjust = -500;
        NoNewPrivileges = true;
        AmbientCapabilities = [ "CAP_SYS_RAWIO" ];
        CapabilityBoundingSet = [ "CAP_SYS_RAWIO" ];
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        PrivateNetwork = true;
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectControlGroups = true;
        RestrictAddressFamilies = [ "AF_UNIX" ];
        DevicePolicy = "closed";
        DeviceAllow = [ "char-alsa rw" ];
      };
    };

    systemd.user.services = lib.mkIf (pipewire.enable && !pipewire.systemWide) {
      beatdropd-pipewire = bridge;
      wireplumber.environment = alsaEnvironment;
    };
    systemd.services.wireplumber.environment = lib.mkIf (
      pipewire.enable && pipewire.systemWide
    ) alsaEnvironment;
    systemd.services.beatdropd-pipewire = lib.mkIf (pipewire.enable && pipewire.systemWide) (
      lib.recursiveUpdate bridge {
        environment.PIPEWIRE_RUNTIME_DIR = "/run/pipewire";
        serviceConfig.User = "pipewire";
      }
    );
  };
}
