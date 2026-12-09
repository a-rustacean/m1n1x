# Install m1n1x beside macOS

The installer resizes the internal drive and adds a boot stub, an EFI partition and a Linux partition. Make and test a backup. Keep this guide on another device for the Recovery step.

Use macOS 26.6.2 or newer, AC power and a reliable internet connection. The installer downloads Apple's restore files for the 26.6.2 boot stub. For the Mac mini's first boot, connect HDMI, a USB keyboard and Ethernet.

## Run the published kit

Extract `m1n1x-installer-macos.zip` and open **m1n1x Installer**. Select **Download kit** and choose a folder to save the extracted kit. Enter the desired size, run the checks, and keep the **new macOS container size** from the report for the Terminal installer. The app is ad hoc signed. If macOS asks for approval, compare the ZIP with the release checksum before opening it. [Installer releases](https://github.com/a-rustacean/m1n1x/releases/latest) · [Apple’s instructions for opening downloaded apps](https://support.apple.com/en-us/102445)

To install from Terminal, run the download script.

```sh
curl -fsSL https://raw.githubusercontent.com/a-rustacean/m1n1x/main/install.sh | /bin/bash
```

The script checks the Mac model, archive and available space. Preflight prints the **new macOS container size** for 60 GB of Linux space. To plan for a different size, end the command with `/bin/bash -s -- 80`, replacing `80` with the size in decimal GB.

## Run a locally built kit

After building with `-o result-kit`, copy the directory out of the Nix store with `cp -RL result-kit m1n1x-kit`. Transfer `m1n1x-kit` to the Mac if you built it elsewhere. [Build commands](https://github.com/a-rustacean/m1n1x#build-a-kit)

In **m1n1x Installer**, select **Choose kit…** and open the extracted kit directory. For the Terminal workflow, open Terminal in that directory and run preflight. Replace `60` with the size in decimal GB you want for Linux.

```sh
bash preflight.command 60
```

Read the output and resolve any failures. Keep the **new macOS container size** it prints. To start the installer, run `bash Install.command`.

## Install and authorize the boot stub

1. After preflight, select **Continue in Terminal** in the app or confirm when the download script asks. The installer may ask for your macOS administrator password.
2. If the installer asks you to resize macOS, enter the **new macOS container size** from preflight. Keep macOS and its recovery partitions. Select the m1n1x entry and review the partition summary before confirming.
3. Wait for the installer to collect local Apple firmware and write the kit, then follow its shutdown instructions.
4. Hold the power button until Startup Options appears. Select m1n1x and follow the Recovery prompts to authorize the boot stub. The Mac restarts into NixOS.

## First boot

The demo logs in as `m4` with passwordless sudo. NetworkManager uses DHCP. Run `sudo nmtui` to connect to Wi-Fi.

```sh
sudo m1n1x-report
findmnt /
findmnt /boot/efi
nmcli device status
lsusb
ls /dev/dri
```

Check root filesystem growth, display, USB input, cold boot and shutdown first. Then test GPU rendering, Wi-Fi, Bluetooth and any Ethernet or USB-C ports you use. Earlier 13-inch M4 Air builds reported NVMe controller crashes during sustained writes of several gigabytes. Test that workload before relying on the Air for important data. Suspend remains disabled. USB4 and USB-C display output use Gravity’s kernel support and still need testing with the direct m1n1x boot path. Camera firmware collection for the expanded boards still needs integration.

The installer saves the Mac's speaker tuning from macOS in its local firmware archive. The setup service tries Apple's download if the archive is missing or its tuning fails verification. It retries when the connection is unavailable. PipeWire can list **Built-in Speakers** while `beatdropd` is still waiting for verified tuning and the speakers are muted. Check tuning and speaker protection with `systemctl status beatdropd-setup beatdropd`.

To load tuning offline on an existing install, copy `/System/Library/Audio/Tunings/AID36` from macOS for the M4 mini or `AID37` for the M4 Air. In NixOS, pass the directory containing the copied `AID` folder to the extractor.

```sh
sudo gravity-beatdrop-extract --macos-root /path/to/copied/tunings --output-dir /var/lib/beatdropd-config
sudo systemctl restart beatdropd-setup.service
```

## Rebuild or recover

From your NixOS flake, run `sudo nixos-rebuild boot --flake .#HOST` and reboot to test the generation. The boot updater checks the live board and EFI partition, keeps the machine's firmware, and saves the original and most recently replaced boot payloads.

If a generation cannot boot, use Startup Options to return to macOS. Run `diskutil list` to find the m1n1x EFI partition immediately beside its Linux partition. Mount it with `diskutil mount IDENTIFIER`. On that volume, copy `m1n1/boot.bin.previous` over `m1n1/boot.bin`, or use `m1n1/boot.bin.original` to restore the initial kit. Eject the EFI volume and reboot.
