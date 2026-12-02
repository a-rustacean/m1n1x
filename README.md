# m1n1x

An experimental bare-metal NixOS module and macOS dual-boot installer for Apple Silicon. Choose the NixOS module and packages for your board.

| Documented Mac | NixOS module | Example | Installer kit under `packages.aarch64-linux` |
| --- | --- | --- | --- |
| M4 Mac mini (2024, `Mac16,10`) | `nixosModules.j773g` | `nixosConfigurations.j773g` | `j773g.installer-kit` |
| 13-inch M4 MacBook Air (2025, `Mac16,12`) | `nixosModules.j713` | `nixosConfigurations.j713` | `j713.installer-kit` |

Each board's package namespace also exports `kernel`, `mesa`, `stage1`, and `stage2`.

The initial target is a local console, internal NVMe root, Ethernet on the mini and USB input. The stack includes the mini's HDMI path, the Air's internal display, the M4 GPU drivers, Wi-Fi and Bluetooth, and the documented boards' USB host support. These need checks on the actual Macs. Internal speakers, USB4 and suspend are outside the current boot profile. See [hardware checks](docs/GUIDE.md#first-boot) and [source notes](docs/SOURCES.md) for the inherited storage issue on the Air.

## Install from macOS

Make a verified backup and read the [dual-boot guide](docs/GUIDE.md) before installing. On a supported Mac with macOS 26.6.2 or newer, run this from Terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/a-rustacean/m1n1x/main/install.sh | /bin/bash
```

The script selects the kit for your Mac, verifies its checksum, and runs read-only preflight before asking to open the installer. It uses 60 GB for the preflight estimate. To use a different size, end the command with `/bin/bash -s -- 80`, substituting your desired size in decimal GB.

GitHub Actions builds both kits on branch pushes and publishes them together after a successful build on `main`. The curl installer uses the [latest installer release](https://github.com/a-rustacean/m1n1x/releases/latest).

## Import the module

In a consumer's `flake.nix`, add `m1n1x` and use its Nixpkgs pin:

```nix
{
  inputs.m1n1x.url = "github:a-rustacean/m1n1x";
  inputs.nixpkgs.follows = "m1n1x/nixpkgs";

  outputs = { self, nixpkgs, m1n1x, ... }: {
    nixosConfigurations.my-mac = nixpkgs.lib.nixosSystem {
      modules = [
        m1n1x.nixosModules.j773g # Use j713 for the 13-inch M4 Air.
        ./configuration.nix
        {
          hardware.m1n1x.image.enable = true;
        }
      ];
    };

    packages.aarch64-linux.installer-kit =
      self.nixosConfigurations.my-mac.config.system.build.installer-kit;
  };
}
```

For a local checkout, use `git+file:///absolute/path/to/m1n1x`. Each module selects its board, defaults to `aarch64-linux`, and wires the kernel, device tree, firmware and boot updater into the system. The host sets `system.stateVersion`, users, access and services. Enable `hardware.graphics`, `hardware.bluetooth` and a network manager in the host if desired. Set `hardware.m1n1x.wifiRegion` to the two-letter country code for the machine's location.

`hardware.m1n1x.image.enable` supplies an ext4 root filesystem and exposes the installer kit under the host's `config.system.build.installer-kit`. The kit contains that host's NixOS system, including its users, services, and packages. Flake-level `packages` are declared by the consumer's `outputs` function, as shown above. Keep the image filesystem UUID when rebuilding after installation. With `image.enable = false`, supply your existing root filesystem in the host. A host can set `hardware.m1n1x.enable = false` when sharing its module list with other machines.

For additional boards, set `hardware.m1n1x.board` to the first Apple identifier in the root device tree `compatible` property, without `apple,`. Set `soc` or `deviceTree` and override the hardware packages as needed. The updater checks the selected board against the live system and the installed payload. Fresh installation also requires the installer source to support that board and `image.macOSModel` to match the target Mac.

## Build and install

Build on `aarch64-linux`, including an ARM Linux VM on macOS. If you already use a Nix remote Linux builder, select the Linux package explicitly from macOS:

```sh
# In the m1n1x checkout, build the bundled console-only M4 mini kit.
nix build .#packages.aarch64-linux.j773g.installer-kit -o result-kit
# For the Air, use packages.aarch64-linux.j713.installer-kit.

# In a consumer flake, build the kit for your host directly.
nix build .#nixosConfigurations.my-mac.config.system.build.installer-kit -o result-kit
# With the package export above, use .#packages.aarch64-linux.installer-kit instead.
```

Use the [dual-boot guide](docs/GUIDE.md) for macOS preflight, Recovery authorization, the first boot and restoring an earlier payload. The demo kits enable local console auto-login with passwordless `sudo`. Build your own host kit for a permanent installation.

```sh
nix flake check --all-systems --no-build # Evaluate on macOS or Linux.
nix flake check                        # Run build checks on ARM Linux.
```

The only flake input is Nixpkgs. Hardware packages fetch pinned upstream sources and apply patches from this checkout. See [source and license information](docs/SOURCES.md).

## Credits and license

[Firn](https://github.com/a-rustacean/Firn) provided packaging, boot code, and tests. The original kernel patch authors and sign-offs are in its [patch history](https://github.com/a-rustacean/Firn/commit/9b58444). Its [source notes](https://github.com/a-rustacean/Firn/blob/f08e0b81061a5fc49442da213ea30c1e36122775/docs/SOURCES.md) record an early M4 mini boot, and its [hardware reports](https://github.com/a-rustacean/Firn/blob/f08e0b81061a5fc49442da213ea30c1e36122775/docs/ISSUES.md) describe the Air's NVMe issue.

[Gravity Linux](https://github.com/GravityLinux) provides the Apple Silicon kernel integration, Graviton bootloader, macOS installer, and Mesa GPU drivers.

<details>
<summary>MIT license and copyright notice</summary>

```text
MIT License

Copyright (c) 2026 Youwes09 and the Firn contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

</details>
