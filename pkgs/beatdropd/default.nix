{
  lib,
  fetchFromGitHub,
  rustPlatform,
  python3,
  pkg-config,
  pipewire,
}:
let
  extractor = python3.pkgs.buildPythonApplication {
    pname = "gravity-firmware";
    version = "2026-12-09";
    pyproject = true;
    build-system = [ python3.pkgs.setuptools ];
    src = fetchFromGitHub {
      owner = "GravityLinux";
      repo = "scripts";
      rev = "6e4b8776141a8b0da13a537cb8ae4147824564fa";
      hash = "sha256-Fgw0NXqPy+8wWAMSM5rog8dhgzLDYYdKAt2Aha8lL7M=";
    };
    checkPhase = ''
      runHook preCheck
      python -m unittest discover -s tests -p test_beatdrop.py
      runHook postCheck
    '';
  };

  profiles = fetchFromGitHub {
    owner = "GravityLinux";
    repo = "packages";
    rev = "187172fc35db06cd901102eb76fba861dfe75317";
    hash = "sha256-WIgPp9TEUezNgsnA25lRCjRSKoewVY2g8QlD5r5U05Q=";
  };
in
rustPlatform.buildRustPackage {
  pname = "beatdropd";
  version = "0.1.0-unstable-2026-12-09";
  src = fetchFromGitHub {
    owner = "GravityLinux";
    repo = "beatdropd";
    rev = "f872eb0b1ba3c6ee429a5cbe2973b90be13d049f";
    hash = "sha256-7aAOtXkoUyxC58+KM9wnVVq4YWvJpkRPQIFhNDjKn6c=";
  };
  cargoHash = "sha256-bWYsIPBfYmPMn+T+72fMR7325l3lX1fe6FFBf4BPJNQ=";
  buildFeatures = [ "pipewire" ];
  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ pipewire ];

  postInstall = ''
    ln -s ${lib.getExe' extractor "gravity-beatdrop-extract"} "$out/bin/gravity-beatdrop-extract"
    install -Dm644 deploy/99-beatdropd.conf "$out/share/wireplumber/wireplumber.conf.d/99-beatdropd.conf"
    install -Dm644 deploy/95-beatdropd.rules "$out/lib/udev/rules.d/95-beatdropd.rules"
    install -Dm644 LICENSE "$out/share/licenses/beatdropd/LICENSE"

    profiles=${profiles}/gravity-audio
    ucm=$out/share/alsa/ucm2/conf.d
    install -Dm644 "$profiles/macaudio-j713.conf" "$ucm/macaudio/MacBook Air J713.conf"
    install -Dm644 "$profiles/macaudio-j713-HiFi.conf" "$ucm/macaudio/j713/HiFi.conf"
    install -Dm644 "$profiles/macaudio-j713-Headphones.conf" "$ucm/macaudio/j713/Headphones.conf"
    install -Dm644 "$profiles/aop_audio-j713.conf" "$ucm/aop_audio/MacBook Air J713 High-Power Audio Interface.conf"
    install -Dm644 "$profiles/macaudio-j715.conf" "$ucm/macaudio/MacBook Air J715 Headphones.conf"
    install -Dm644 "$profiles/macaudio-j715-HiFi.conf" "$ucm/macaudio/j715/HiFi.conf"
    install -Dm644 "$profiles/macaudio-j715-Headphones.conf" "$ucm/macaudio/j715/Headphones.conf"
    install -Dm644 "$profiles/aop_audio-j715.conf" "$ucm/aop_audio/MacBook Air J715 High-Power Audio Interface.conf"
    install -Dm644 "$profiles/macaudio-j604.conf" "$ucm/macaudio/MacBook Pro J604.conf"
    install -Dm644 "$profiles/macaudio-j604-HiFi.conf" "$ucm/macaudio/j604/HiFi.conf"
    install -Dm644 "$profiles/macaudio-j604-Headphones.conf" "$ucm/macaudio/j604/Headphones.conf"
    for board in j604 j614 j616; do
      install -Dm644 "$profiles/aop_audio-$board.conf" "$ucm/aop_audio/MacBook Pro ''${board^^} High-Power Audio Interface.conf"
    done
    install -Dm644 "$profiles/LICENSE.alsa-ucm-conf-asahi" "$out/share/licenses/beatdropd/LICENSE.alsa-ucm-conf-asahi"
  '';

  meta = {
    description = "Gravity's speaker tuning and protection daemon for Apple Silicon Macs";
    license = lib.licenses.gpl2Plus;
    mainProgram = "beatdropd";
    platforms = [ "aarch64-linux" ];
  };
}
