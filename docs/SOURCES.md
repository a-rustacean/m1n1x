# Sources

| Component | Source commit |
| --- | --- |
| Linux 7.3, source for Gravity's `7.3.0-544.gravity` | [`1ebf762`](https://github.com/GravityLinux/linux/commit/1ebf7621b8b1de5fe4494f13ef849e18679cbf36) |
| Graviton, source for Gravity's `1.6.1-119.gravity` package | [`fb1d12f`](https://github.com/GravityLinux/bootloader/commit/fb1d12f4cb3105052c784507516f923fa59b0afe) |
| Gravity Python installer, `air-j713` branch | [`0229f12`](https://github.com/GravityLinux/installer/commit/0229f1285e4a925a9d6ed12a9e087c125ec57b1d) |
| Gravity Swift installer UI 0.1.7 | [`1db840c`](https://github.com/GravityLinux/installer/commit/1db840c09ebe786747c4df7861d8226aa18cac40) |
| Gravity Mesa 26.3.1, source for Gravity's `115.gravity` package | [`997e7ee`](https://github.com/GravityLinux/mesa/commit/997e7ee7894983cdfb109f0d024f4940d0f5fd2f) |
| Gravity beatdropd, source for `0.1.0-12.gravity` | [`f872eb0`](https://github.com/GravityLinux/beatdropd/commit/f872eb0b1ba3c6ee429a5cbe2973b90be13d049f) |
| Gravity speaker tuning extractor | [`6e4b877`](https://github.com/GravityLinux/scripts/commit/6e4b8776141a8b0da13a537cb8ae4147824564fa) |
| Gravity ALSA profiles for M4 laptops | [`187172f`](https://github.com/GravityLinux/packages/tree/187172fc35db06cd901102eb76fba861dfe75317/gravity-audio) |

Nixpkgs is the only flake input. The hardware packages fetch these commits and apply the patches in this repository. Kernel, Graviton and Mesa updates need to be tested together because the device tree, GPU handoff and firmware interfaces span all three. [Patch notes](PATCHES.md)

The kernel, Graviton, Mesa and speaker tooling follow Gravity's stable package manifest. The December 13 kernel updates GPU memory management, DART invalidation and the DCP and audio resume paths. Graviton restores PCIe adapter tunables used for USB4 and Thunderbolt tunneling. Mesa updates the Apple GPU compiler and Vulkan memory-budget accounting. [Gravity source manifest](https://github.com/GravityLinux/packages/blob/244ea67627d8c33ea27a69189a87f34ec5b2b237/sources.json)

The Python installer on `air-j713` handles direct Graviton boot and uses the local board registry for restore and radio firmware. The macOS app builds selected SwiftUI components from Gravity's installer and uses the same m1n1x kit, preflight and Terminal install flow. Build the app on arm64 macOS with Xcode or the Command Line Tools using `bash pkgs/installer-gui/build.sh 'm1n1x Installer.app'`. [Gravity Swift installer](https://github.com/GravityLinux/installer/tree/1db840c09ebe786747c4df7861d8226aa18cac40)

The M4 stack uses Gravity's `gravity` kernel module and Vulkan driver, with Zink for accelerated OpenGL. GPU thermals and rendering under load need hardware validation.

Upstream licenses apply to their sources and patches. The kit includes component license notices and collects Apple firmware from the target Mac during installation.

## Additional boards

Import a board module and set `hardware.m1n1x.board` to the primary Apple board identifier in the root device tree's `compatible` property, without the `apple,` prefix. Adjust `soc`, `deviceTree`, or the hardware packages under `hardware.m1n1x.packages` as needed. The updater checks both the live board and the installed payload. A fresh install also needs a board profile in the installer source and a matching `hardware.m1n1x.image.macOSModel`.
