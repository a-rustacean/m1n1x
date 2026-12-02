{
  callPackage,
  runCommand,
  python3,
  path,
  config,
  installer,
}:
let
  cfg = config.hardware.m1n1x;
  inherit (config.system.build) toplevel;

  rootImage = callPackage "${toString path}/nixos/lib/make-ext4-fs.nix" {
    storePaths = [ toplevel ];
    volumeLabel = cfg.image.label;
    uuid = cfg.image.rootUuid;
  };
in
assert
  cfg.image.macOSModel != null
  || throw "Set hardware.m1n1x.image.macOSModel to build a kit for this board.";
runCommand "m1n1x-kit-${cfg.board}"
  {
    nativeBuildInputs = [ python3 ];
    passthru = { inherit rootImage toplevel; };
  }
  ''
    cp ${rootImage} root.ext4
    chmod u+w root.ext4
    size=$(stat -c %s root.ext4)
    truncate -s $(( (size + 1048575) / 1048576 * 1048576 )) root.ext4
    touch -d @1 root.ext4

    python3 -I ${./make-kit.py} \
      --installer ${installer} \
      --installer-src ${installer.src} \
      --board ${cfg.board} \
      --model ${cfg.image.macOSModel} \
      --m1n1x-boot ${../m1n1x-boot/m1n1x-boot.py} \
      --root-image root.ext4 \
      --loader ${toplevel}/m1n1.bin \
      --kernel ${toplevel}/kernel \
      --dtb ${toplevel}/m1n1.dtb \
      --initrd ${toplevel}/initrd \
      --kernel-params ${toplevel}/kernel-params \
      --init ${toplevel}/init \
      --os-name m1n1x \
      --install-command ${./Install.command} \
      --preflight ${./preflight.command} \
      --start-here ${./START-HERE.md} \
      --guide ${../../docs/GUIDE.md} \
      --sources ${../../docs/SOURCES.md} \
      --patches ${../../docs/PATCHES.md} \
      --out "$out"
  ''
