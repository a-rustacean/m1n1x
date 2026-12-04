# Sources

| Component | Source commit |
| --- | --- |
| Linux 7.3 with Gravity's December 4 Apple Silicon integration | [`4111800`](https://github.com/GravityLinux/linux/commit/4111800fbd713fab57ab2b6328aca320ca7881e9) |
| Graviton, Gravity's fork of Asahi m1n1 | [`5b9c348`](https://github.com/GravityLinux/bootloader/commit/5b9c348d259ff85ad03949224c8d7dc8d9278989) |
| Gravity macOS installer, `air-j713` branch | [`f54140e`](https://github.com/GravityLinux/installer/commit/f54140ea4957363c6fcdd8f1699b2e38730603ab) |
| Gravity Mesa 26.3.1 | [`e12bd5c`](https://github.com/GravityLinux/mesa/commit/e12bd5c6c3b6627b4f6d72cbb0f89e6466f9acf2) |

Nixpkgs is the only flake input. The hardware packages fetch these commits and apply the patches in this repository. Kernel, Graviton and Mesa updates need to be tested together because the device tree, GPU handoff and firmware interfaces span all three. [Patch notes](PATCHES.md)

The M4 stack uses Gravity's `gravity` kernel module and Vulkan driver, with Zink for accelerated OpenGL. The previous `asahi_m4` cooling code targeted the removed driver. GPU thermals and rendering under load need hardware validation with the new stack. The installer follows `air-j713` for both board profiles.

Upstream licenses apply to their sources and patches. The kit includes component license notices and collects Apple firmware from the target Mac during installation.

## Additional boards

Import a board module and set `hardware.m1n1x.board` to the primary Apple board identifier in the root device tree's `compatible` property, without the `apple,` prefix. Adjust `soc`, `deviceTree`, or the hardware packages under `hardware.m1n1x.packages` as needed. The updater checks both the live board and the installed payload. A fresh install also needs a board profile in the installer source and a matching `hardware.m1n1x.image.macOSModel`.
