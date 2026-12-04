{ config, pkgs, ... }:
{
  hardware.m1n1x.image.enable = true;
  hardware.graphics.enable = true;
  hardware.bluetooth.enable = true;

  networking.hostName = "m1n1x-${config.hardware.m1n1x.board}";
  networking.networkmanager.enable = true;

  # The demo is accessed at the local console. Supply your own access policy
  # when using the module in a persistent machine configuration.
  services.getty.autologinUser = "m4";
  users.users.m4 = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
  };
  security.sudo.wheelNeedsPassword = false;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  environment.systemPackages = with pkgs; [
    git
    iw
    pciutils
    usbutils
  ];
  # Keep the state version used by existing demo installations.
  system.stateVersion = "26.05";
}
