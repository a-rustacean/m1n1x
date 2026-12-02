# Install m1n1x beside macOS

The installer is experimental. It resizes macOS and adds a boot stub, an EFI partition and a Linux partition to the internal drive. Make and test a current backup before resizing. Keep this guide on another device for the Recovery step.

| Mac | Apple model | Board | Kit under `packages.aarch64-linux` |
| --- | --- | --- | --- |
| M4 Mac mini (2024) | `Mac16,10` | `j773g` | `j773g.installer-kit` |
| 13-inch M4 MacBook Air (2025) | `Mac16,12` | `j713` | `j713.installer-kit` |

## Download and run preflight

The macOS host must run 26.6.2 or newer. The installer downloads Apple files for the pinned 26.6.2 boot stub. Connect AC power and reliable internet. On the mini, connect HDMI, a USB keyboard and Ethernet for the first boot.

From macOS Terminal, download the published kit for your Mac and run preflight:

```sh
curl -fsSL https://raw.githubusercontent.com/a-rustacean/m1n1x/main/install.sh | /bin/bash
```

The command verifies the archive, checks space and board identity, then asks before starting the installer. Preflight prints the requested **new macOS container size** for 60 GB of Linux space. Use `/bin/bash -s -- 80` at the end of the command to check a different size in decimal GB. Resolve any preflight failure first.

## Build your own kit

On an `aarch64-linux` machine or VM with Nix and flakes enabled, build the kit for your board:

```sh
nix build .#packages.aarch64-linux.j773g.installer-kit -o result-kit
# For the 13-inch Air: nix build .#packages.aarch64-linux.j713.installer-kit -o result-kit
cp -RL result-kit m1n1x-kit
```

Copy `m1n1x-kit` to the Mac if using a separate builder.

From macOS Terminal in the kit directory:

```sh
bash preflight.command 60
bash Install.command --verify-only
```

Choose how many decimal GB to allocate to Linux (60 in this example). Preflight prints the requested **new macOS container size** and checks space, board identity and kit hashes. Resolve any failure first.

## Install and authorize the boot stub

1. Confirm when the download command asks to start the installer. For a locally built kit, run `bash Install.command` from the kit directory. The installer asks for your macOS administrator password.
2. If you need to make free space, select the resize option and enter the **new macOS container size** printed by preflight. Keep macOS and the recovery partitions. Select the m1n1x entry and review the partition summary before confirming.
3. Let the installer finish collecting local Apple firmware and writing the kit. Follow its instructions to shut down.
4. Hold the power button until Startup Options appears. Select m1n1x and follow the Recovery prompts to authorize the new boot stub for this installation. The installer then restarts the Mac into NixOS.

## First boot

The included demo logs `m4` in automatically at the local console and grants it passwordless `sudo`. Use a custom configuration with your own access settings for a permanent installation. The demo uses NetworkManager and DHCP. For Wi-Fi, run `sudo nmtui`; the Wi-Fi regulatory region can be set in the host module.

```sh
sudo m1n1x-report
findmnt /
findmnt /boot/efi
nmcli device status
lsusb
ls /dev/dri
```

On a first successful boot, check that the root filesystem grew, the expected console and USB input work, and the machine can shut down and cold boot. Then check display, rendering, Ethernet, Wi-Fi, Bluetooth and the USB ports you use. The kernel profile leaves the internal speaker codecs, suspend and USB4 disabled. Audio support needs board-specific driver and speaker protection validation before it can be enabled in this profile.

After building a generation of your host configuration, install it with `sudo nixos-rebuild boot --flake .#HOST`. Reboot to test it. The updater checks the live Apple board and EFI partition, preserves the machine's firmware and keeps the original and most recent replaced boot payloads. See the [source notes](SOURCES.md) for the inherited M4 storage caveat.

## Recover a boot payload from macOS

Use Startup Options to start macOS. Run `diskutil list` and identify the **m1n1x** EFI partition immediately beside its Linux partition. Mount that EFI volume with `diskutil mount IDENTIFIER` and inspect its `m1n1/` directory. On that volume, copy `m1n1/boot.bin.previous` onto `m1n1/boot.bin`, or restore `m1n1/boot.bin.original` for the initial kit. Eject the EFI volume before rebooting. Only files on the m1n1x EFI volume are involved in this recovery procedure.
