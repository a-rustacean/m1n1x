# Sources

| Component | Source commit |
| --- | --- |
| Linux 7.3, source for Gravity's `7.3.0-542.gravity` | [`c445747`](https://github.com/GravityLinux/linux/commit/c4457476daa4ab192877cf526d7cee6abcf71838) |
| Graviton, source for Gravity's `1.6.1-117.gravity` package | [`5b9c348`](https://github.com/GravityLinux/bootloader/commit/5b9c348d259ff85ad03949224c8d7dc8d9278989) |
| Gravity Python installer, `air-j713` branch | [`0229f12`](https://github.com/GravityLinux/installer/commit/0229f1285e4a925a9d6ed12a9e087c125ec57b1d) |
| Gravity Swift installer UI | [`f258b8c`](https://github.com/GravityLinux/installer/commit/f258b8ccae20993832f7d03b9472dd57e3ee80a4) |
| Gravity Mesa 26.3.1, source for Gravity's `114.gravity` package | [`7660167`](https://github.com/GravityLinux/mesa/commit/76601676d119a064a12a38054b7068ea5e544703) |
| Gravity beatdropd, source for `0.1.0-12.gravity` | [`f872eb0`](https://github.com/GravityLinux/beatdropd/commit/f872eb0b1ba3c6ee429a5cbe2973b90be13d049f) |
| Gravity speaker tuning extractor | [`6e4b877`](https://github.com/GravityLinux/scripts/commit/6e4b8776141a8b0da13a537cb8ae4147824564fa) |
| Gravity ALSA profiles for M4 laptops | [`187172f`](https://github.com/GravityLinux/packages/tree/187172fc35db06cd901102eb76fba861dfe75317/gravity-audio) |

Nixpkgs is the only flake input. The hardware packages fetch these commits and apply the patches in this repository. Kernel, Graviton and Mesa updates need to be tested together because the device tree, GPU handoff and firmware interfaces span all three. [Patch notes](PATCHES.md)

The kernel, Graviton and Mesa pins follow Gravity's stable package manifest. The December 9 kernel release adds the Rust IOMFB display engine and includes M4 Pro Mac mini HDMI, fan and GPU fixes. The speaker tooling also follows Gravity's stable pins, including revised Apple OTA tuning extraction and verification. Graviton's newer J773s commit changes its early display path, which m1n1x builds with `NO_DISPLAY=1`. [Gravity source manifest](https://github.com/GravityLinux/packages/blob/bfae711952e6b0edf4b1f1bbb77eff12e7a2351e/sources.json) · [Graviton early display change](https://github.com/GravityLinux/bootloader/commit/0a9093694695c7f8ff423c056753576e10c98688)

The Python installer on `air-j713` handles direct Graviton boot and uses the local board registry for restore and radio firmware. The macOS app builds the selected SwiftUI components from Gravity's new installer and uses the same m1n1x kit, preflight and Terminal install flow. Build the app on arm64 macOS with Xcode or the Command Line Tools using `bash pkgs/installer-gui/build.sh 'm1n1x Installer.app'`. [Gravity Swift installer](https://github.com/GravityLinux/installer/tree/f258b8ccae20993832f7d03b9472dd57e3ee80a4)

The M4 stack uses Gravity's `gravity` kernel module and Vulkan driver, with Zink for accelerated OpenGL. GPU thermals and rendering under load need hardware validation.

Upstream licenses apply to their sources and patches. The kit includes component license notices and collects Apple firmware from the target Mac during installation.

## Additional boards

Import a board module and set `hardware.m1n1x.board` to the primary Apple board identifier in the root device tree's `compatible` property, without the `apple,` prefix. Adjust `soc`, `deviceTree`, or the hardware packages under `hardware.m1n1x.packages` as needed. The updater checks both the live board and the installed payload. A fresh install also needs a board profile in the installer source and a matching `hardware.m1n1x.image.macOSModel`.
