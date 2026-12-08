# Sources

| Component | Source commit |
| --- | --- |
| Linux 7.3, source for Gravity's `7.3.0-539.gravity` | [`1f04561`](https://github.com/GravityLinux/linux/commit/1f0456152eb5c87018fbd26b6f1b7773d5dfb6ef) |
| Graviton, source for Gravity's `1.6.1-117.gravity` package | [`5b9c348`](https://github.com/GravityLinux/bootloader/commit/5b9c348d259ff85ad03949224c8d7dc8d9278989) |
| Gravity Python installer, `air-j713` branch | [`0229f12`](https://github.com/GravityLinux/installer/commit/0229f1285e4a925a9d6ed12a9e087c125ec57b1d) |
| Gravity Mesa 26.3.1, source for Gravity's `114.gravity` package | [`7660167`](https://github.com/GravityLinux/mesa/commit/76601676d119a064a12a38054b7068ea5e544703) |
| Gravity beatdropd, source for `0.1.0-9.gravity` | [`2f9b216`](https://github.com/GravityLinux/beatdropd/commit/2f9b2168d99d82b0984ef18d5e91a3df01a91d14) |
| Gravity speaker tuning extractor | [`f14e380`](https://github.com/GravityLinux/scripts/commit/f14e380e42577db82e2dedfd797445904ea363f2) |
| Gravity ALSA profiles for M4 laptops | [`187172f`](https://github.com/GravityLinux/packages/tree/187172fc35db06cd901102eb76fba861dfe75317/gravity-audio) |

Nixpkgs is the only flake input. The hardware packages fetch these commits and apply the patches in this repository. Kernel, Graviton and Mesa updates need to be tested together because the device tree, GPU handoff and firmware interfaces span all three. [Patch notes](PATCHES.md)

The kernel, Graviton and Mesa pins follow Gravity's stable package manifest, including its December 7 kernel and Mesa updates. m1n1x uses the Python installer on `air-j713` for direct Graviton boot. The local board registry supplies restore and radio profiles adapted from the production installer. Gravity's production installer now ships a Swift app. [Stable promotion](https://github.com/GravityLinux/packages/commit/33e481274532299ac3e79ef6bcdeb24256fbd799) · [Kernel update](https://github.com/GravityLinux/packages/commit/86f888e5df49db58363a1e7da8d661980b254ddd) · [Mesa update](https://github.com/GravityLinux/packages/commit/3d65347f0e22318fcaac6293b52c608346823745) · [Production installer](https://github.com/GravityLinux/installer/commit/70f0a852edc12a954ed84dbff3cb199971abe842)

The M4 stack uses Gravity's `gravity` kernel module and Vulkan driver, with Zink for accelerated OpenGL. GPU thermals and rendering under load need hardware validation.

Upstream licenses apply to their sources and patches. The kit includes component license notices and collects Apple firmware from the target Mac during installation.

## Additional boards

Import a board module and set `hardware.m1n1x.board` to the primary Apple board identifier in the root device tree's `compatible` property, without the `apple,` prefix. Adjust `soc`, `deviceTree`, or the hardware packages under `hardware.m1n1x.packages` as needed. The updater checks both the live board and the installed payload. A fresh install also needs a board profile in the installer source and a matching `hardware.m1n1x.image.macOSModel`.
