{
  lib,
  writeShellApplication,
  coreutils,
  gawk,
  gnugrep,
  iproute2,
  util-linux,
  systemd,
  callPackage,
  efiMountPoint,
}:
writeShellApplication {
  name = "m1n1x-report";
  runtimeInputs = [
    coreutils
    gawk
    gnugrep
    iproute2
    util-linux
    systemd
    (callPackage ../m1n1x-boot { })
  ];
  bashOptions = [ ];
  text = ''
    efi=${lib.escapeShellArg efiMountPoint}
  ''
  + lib.readFile ./m1n1x-report.sh;
}
