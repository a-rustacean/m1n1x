{
  lib,
  stdenvNoCC,
  callPackage,
  python3,
}:
let
  installer = callPackage ../installer/source.nix { };
in
stdenvNoCC.mkDerivation {
  pname = "m1n1x-boot";
  version = "0.4.0";
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./m1n1x-boot.py
      ./test_m1n1x_boot.py
    ];
  };

  nativeBuildInputs = [ python3 ];
  buildInputs = [ python3 ];

  PAYLOADS_PY = "${installer}/src/payloads.py";

  doCheck = true;
  checkPhase = ''
    runHook preCheck
    python3 -I -m unittest discover -s . -p 'test_*.py' -v 2>&1 | tee test.log
    grep -q 'skipped' test.log && { echo "contract tests did not run" >&2; exit 1; }
    runHook postCheck
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 m1n1x-boot.py $out/bin/m1n1x-boot
    patchShebangs --host $out/bin/m1n1x-boot
    runHook postInstall
  '';

  meta = {
    description = "Write m1n1 boot.bin for a NixOS generation";
    mainProgram = "m1n1x-boot";
    platforms = lib.platforms.linux;
  };
}
