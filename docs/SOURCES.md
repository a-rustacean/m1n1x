# Source pins and hardware status

| Component | Source commit |
| --- | --- |
| Linux 7.3, Gravity integration for Apple Silicon | [`c7e7b86`](https://github.com/GravityLinux/linux/commit/c7e7b86aed0c4c052851e5c3b2c02088c0602f02) |
| Graviton, Gravity's fork of Asahi m1n1 | [`ac17c97`](https://github.com/GravityLinux/bootloader/commit/ac17c97fc15c91fcdfd6009f5788f808558fe26f) |
| Gravity macOS installer, `air-j713` branch | [`f54140e`](https://github.com/GravityLinux/installer/commit/f54140ea4957363c6fcdd8f1699b2e38730603ab) |
| Gravity Mesa | [`f66f380`](https://github.com/GravityLinux/mesa/commit/f66f380c648551249df5ba8538983279ca800985) |

The pins form one direct-m1n1 boot stack. Newer Gravity integration and Mesa snapshots have diverged and need a kernel, loader, device-tree and GPU compatibility pass together. The newer Graviton tree has incorporated trust cache reservation and changed GPU handoff. It also needs the remaining direct-boot patches rebased. The kernel here backports Gravity's BCM4388 revision-six Wi-Fi fix. Local patches generate the corresponding firmware aliases and make the Bluetooth driver load address-matched calibration from the boot firmware archive.

The upstream licenses apply to their source and patches. The installer kit includes its component license notices. Apple firmware is collected from the target Mac during installation. See the README credits for project and patch attribution.

Display, networking, USB, and GPU behavior still need hardware testing for this checkout. Earlier J713 kernels have reported NVMe controller crashes under sustained multi-gigabyte writes. That workload remains part of hardware qualification. Internal speaker support requires separate driver and speaker protection validation for each board.

Local patch contents and reasons are recorded in [PATCHES.md](PATCHES.md).
