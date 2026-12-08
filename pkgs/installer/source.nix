{
  lib,
  applyPatches,
  fetchFromGitHub,
}:
applyPatches {
  name = "gravity-installer-m1n1x";
  src = fetchFromGitHub {
    owner = "GravityLinux";
    repo = "installer";
    # Python air-j713 branch with radio firmware profiles for both boards.
    rev = "0229f1285e4a925a9d6ed12a9e087c125ec57b1d";
    hash = "sha256-pWt7bFp3ryukFrgiFzCUHAlRqD7AJSbaNSlaAtyJcfo=";
  };
  patches = lib.filesystem.listFilesRecursive ./patches;
  postPatch = ''
    cp ${../../modules/boards.json} gravity_firmware/m1n1x-boards.json
  '';
}
