{ config, lib, ... }:
let
  cfg = config.hardware.m1n1x;
in
{
  config = lib.mkIf cfg.enable {
    hardware.graphics.package = lib.mkOverride 999 cfg.packages.mesa;
  };
}
