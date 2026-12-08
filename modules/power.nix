# Sleep does not work yet, so a closed lid powers off.
{ config, lib, ... }:
let
  board = (import ./boards.nix).${config.hardware.m1n1x.board} or { };
in
{
  config = lib.mkIf config.hardware.m1n1x.enable {
    boot.kernelModules = [ "apple_soc_cpufreq" ];
    # Lets the Wi-Fi and Bluetooth link enter L1.2 when idle.
    boot.kernelParams = [
      "pcie_aspm.policy=powersupersave"
      # Gravity's memory/fabric vote touches CPM registers; not qualified here.
      "apple_pmp_report.cpu_vote=0"
    ];

    # The gains power_allocator estimates for the hot spot limit-cycle
    # between 95 and 115 C. These hold it at 105 C with a single overshoot.
    services.udev.extraRules = lib.mkIf (config.hardware.m1n1x.board == "j713") ''
      ACTION=="add", SUBSYSTEM=="thermal", KERNEL=="thermal_zone*", ATTR{type}=="cpu-thermal", ATTR{k_po}="205", ATTR{k_pu}="100", ATTR{k_i}="52"
    '';

    systemd.sleep.settings.Sleep = {
      AllowSuspend = lib.mkDefault "no";
      AllowHibernation = lib.mkDefault "no";
      AllowHybridSleep = lib.mkDefault "no";
      AllowSuspendThenHibernate = lib.mkDefault "no";
    };
    services.logind.settings.Login = lib.mkIf (board.laptop or false) {
      HandleLidSwitch = lib.mkDefault "poweroff";
      HandleLidSwitchExternalPower = lib.mkDefault "poweroff";
      HandleLidSwitchDocked = lib.mkDefault "ignore";
      HandleSuspendKey = lib.mkDefault "ignore";
      HandleHibernateKey = lib.mkDefault "ignore";
    };
  };
}
