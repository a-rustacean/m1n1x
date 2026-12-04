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
    install -Dm644 ${installer}/installer.tar.gz "$out/installer.tar.gz"
    cp -R ${installer}/notices "$out/"
    install -m755 ${./Install.command} "$out/Install.command"
    install -m755 ${./preflight.command} "$out/preflight.command"
    install -m644 ${./START-HERE.md} "$out/START-HERE.md"
    install -m644 ${../../docs/GUIDE.md} "$out/GUIDE.md"
    install -m644 ${../../docs/SOURCES.md} "$out/SOURCES.md"
    install -m644 ${../../docs/PATCHES.md} "$out/PATCHES.md"
    install -m644 ${../../LICENSE} "$out/LICENSE"
    sed -n '/^## Credits$/,$p' ${../../README.md} > "$out/README.md"

    cp ${rootImage} root.ext4
    chmod u+w root.ext4
    size=$(stat -c %s root.ext4)
    truncate -s $(( (size + 1048575) / 1048576 * 1048576 )) root.ext4
    touch -d @1 root.ext4

    python3 -I ${./make-kit.py} \
      --installer-src ${installer.src} \
      --board ${cfg.board} \
      --model ${cfg.image.macOSModel} \
      --m1n1x-boot ${../m1n1x-boot/m1n1x-boot.py} \
      --root-image root.ext4 \
      --system ${toplevel} \
      --out "$out"
  ''
