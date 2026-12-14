# Local patches

Patch numbers below match the filenames in each series. Patch headers record authors, substantive assistance and original sign-offs. [Source pins](SOURCES.md)

When updating a pin, apply the local patches in order, drop patches carried upstream and rebuild the affected kits. Check cold boot and boot updates on the target Macs before treating the new stack as hardware-tested.

## Linux

| Patch in `pkgs/linux/patches` | Purpose |
| --- | --- |
| 0001 | Add bindings used by the M4 device trees, including PMU, SMC, GPU and fixed-host USB-C PHY. |
| 0002 | Keep the CPU thermal cap, T8132 PMU and idle support, PMP reports, and platform fixes used by the M4 drivers. |
| 0003 | Preserve Apple display cadence and vblank completion across the Rust IOMFB transition. |
| 0004 | Retain the direct Graviton handoff and the local J713 CPU and chassis thermal limits. Remove the live U-Boot trackpad handoff on M4 laptops. |
| 0005 | Load Bluetooth calibration by device address from the local firmware archive when direct boot omits the U-Boot property. |

## Graviton

| Patch in `pkgs/m1n1/patches` | Purpose |
| --- | --- |
| `stage1/0001` | Leave ANS stopped for Linux to reset. The PMGR reset can hang affected Airs at the Apple logo. |
| `stage1/0002`, `stage2/0005` | Recognize macOS 27.2 firmware in both stages. |
| `stage2/0001` | Continue boot with the GPU disabled if T8132 GPU handoff fails. |
| `stage2/0002`, `stage2/0003` | Keep MTP firmware mappings and merge adjacent ASC segments before rounding their bounds. |
| `stage2/0004` | Keep the initrd out of the CTRR range so Linux can free it after unpacking. |

The BCM4388 revision-six Wi-Fi mapping and iBoot trust-cache reservation now come from upstream.

## Installer and Mesa

| Patch | Purpose |
| --- | --- |
| `pkgs/installer/patches/0001` | Build the next boot object from m1n1, the Linux kernel, device tree, initramfs and target Mac firmware. |
| `pkgs/installer/patches/0002` | Skip unrelated files and accept the extra Wi-Fi module property in macOS 26 archives. |
| `pkgs/installer/patches/0003` | Export the BCM4388 C2 firmware aliases used by the kernel on both boards. |
| `pkgs/installer/patches/0004` | Offer the Air's macOS 27.2 restore image and recovery fallback. The shipped kit selects 26.6.2. |
| `pkgs/installer/patches/0005` | Save the Mac's local speaker tuning for offline setup on the first Linux boot. |
| `pkgs/installer/patches/0006` | Extend restore selection and radio firmware collection to the expanded M4 board registry. |
| `pkgs/installer-gui/0001` | Adapt the Swift installer's interface components for m1n1x kit selection and preflight. |
| `pkgs/mesa/opencl.patch` | Adapt the Nixpkgs OpenCL patch for Gravity Mesa's LLVM configuration and leave the Rusticl ICD to Nixpkgs. |

The Python installer now includes both Mac mini Bluetooth vendors and resolves hardlinks in its firmware archive tests upstream. The local Wi-Fi alias patch builds on those tests.

## BlueZ

BlueZ 5.87 gets the upstream fix for reusing cached Bluetooth audio endpoints after a reconnect. BlueZ 5.88 includes the fix. [Upstream commit](https://github.com/bluez/bluez/commit/b7d71e5067856b0daf2f1f73b3fc95483236610e)
