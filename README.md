# m1n1x

Run NixOS directly on an Apple Silicon Mac alongside macOS. m1n1x provides board-specific NixOS modules and macOS installer kits.

| Mac | Board | NixOS module | Installer kit |
| --- | --- | --- | --- |
| Mac mini (M4) (`Mac16,10`) | `j773g` | `nixosModules.j773g` | `j773g.installer-kit` |
| Mac mini (M4 Pro) (`Mac16,11`) | `j773s` | `nixosModules.j773s` | `j773s.installer-kit` |
| 13-inch MacBook Air (M4) (`Mac16,12`) | `j713` | `nixosModules.j713` | `j713.installer-kit` |
| 15-inch MacBook Air (M4) (`Mac16,13`) | `j715` | `nixosModules.j715` | `j715.installer-kit` |
| 14-inch MacBook Pro (M4) (`Mac16,1`) | `j604` | `nixosModules.j604` | `j604.installer-kit` |
| 14-inch MacBook Pro (M4 Pro) (`Mac16,8`) | `j614s` | `nixosModules.j614s` | `j614s.installer-kit` |
| 14-inch MacBook Pro (M4 Max) (`Mac16,6`) | `j614c` | `nixosModules.j614c` | `j614c.installer-kit` |
| 16-inch MacBook Pro (M4 Pro) (`Mac16,7`) | `j616s` | `nixosModules.j616s` | `j616s.installer-kit` |
| 16-inch MacBook Pro (M4 Max) (`Mac16,5`) | `j616c` | `nixosModules.j616c` | `j616c.installer-kit` |
| 24-inch iMac (M4, two ports) (`Mac16,2`) | `j623` | `nixosModules.j623` | `j623.installer-kit` |
| 24-inch iMac (M4, four ports) (`Mac16,3`) | `j624` | `nixosModules.j624` | `j624.installer-kit` |

The new kits use Gravity’s M4 kernel and still need physical boot and peripheral testing. The iMac profiles use Gravity’s device trees and radio mappings verified against Apple firmware. [Gravity board profiles](https://github.com/GravityLinux/installer/blob/945ed10ee68637715fb5d780d2a2bc6ea036eb06/docs/m4-boards.md) · [Source pins](docs/SOURCES.md)

The M4 Max Mac Studio (`j575c`) still needs a device tree for Gravity’s kernel and Graviton. Aurora’s tested board tree uses additional kernel files and a different bootloader. [M4 Max Mac Studio hardware report](https://github.com/aurora-silicon/linux/issues/1498)

## Install from macOS

Back up your Mac and use macOS 26.6.2 or newer. Download `m1n1x-installer-macos.zip` from the latest installer release. The app downloads the kit for your Mac or opens a locally built kit, checks it and shows the space to keep for macOS. Continue in Terminal for partitioning and follow the Recovery prompts to authorize the boot stub. [Installer releases](https://github.com/a-rustacean/m1n1x/releases/latest) · [Installation guide](docs/GUIDE.md)

You can also start from Terminal.

```sh
curl -fsSL https://raw.githubusercontent.com/a-rustacean/m1n1x/main/install.sh | /bin/bash
```

The script selects and verifies the kit from the latest release, runs read-only preflight, and asks before starting the installer. Preflight plans for 60 GB of Linux space. Use `/bin/bash -s -- 80` to plan for 80 GB.

The published kits boot to a local console with automatic login and passwordless sudo. Build a kit with your own users and access settings for a permanent install.

## Use with your NixOS flake

The modules target `nixos-26.11` and `nixos-unstable`. Choose your own Nixpkgs input and import your board module. Set `system.stateVersion`, users and services in `configuration.nix`.

```nix
{
  inputs.m1n1x.url = "github:a-rustacean/m1n1x";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  nixConfig = {
    extra-substituters = [ "https://m1n1x.cachix.org" ];
    extra-trusted-public-keys = [
      "m1n1x.cachix.org-1:xuz7OQvfC7f1THpVhkLYe1+8Hm7g698r7bOFrPvrWbk="
    ];
  };

  outputs = { self, nixpkgs, m1n1x, ... }: {
    nixosConfigurations.my-mac = nixpkgs.lib.nixosSystem {
      modules = [
        m1n1x.nixosModules.j773g # Select the module for your Mac.
        ./configuration.nix
        { hardware.m1n1x.image.enable = true; }
      ];
    };

    packages.aarch64-linux.installer-kit =
      self.nixosConfigurations.my-mac.config.system.build.installer-kit;
  };
}
```

The optional `nixConfig` block lets Nix download matching packages from the public cache. Accept the flake settings when prompted. For system-wide use on NixOS, add the same two settings under `nix.settings` in your host configuration.

To build m1n1x's bundled kits and packages with your Nixpkgs input too, add `inputs.m1n1x.inputs.nixpkgs.follows = "nixpkgs";`.

The module sets up the kernel, boot updater, device tree, firmware and audio. Set `hardware.m1n1x.audio.enable = false` to disable the managed PipeWire and speaker protection services. Enable graphics, Bluetooth and a network manager in your host as needed. Set `hardware.m1n1x.wifiRegion` to your two-letter country code.

With `hardware.m1n1x.image.enable = true`, the host gets an ext4 root image and `config.system.build.installer-kit`. The flake-level package alias above is optional. If you install from the kit, keep its root UUID when rebuilding. To use an existing root filesystem, leave image generation disabled and declare that filesystem in your host. Set `hardware.m1n1x.enable = false` on hosts that share the module list but use a different platform. [Additional boards](docs/SOURCES.md#additional-boards)

## Build a kit

Use an `aarch64-linux` machine, VM or Nix remote builder.

```sh
# Bundled M4 Mac mini demo, from this repository. Use j713 for the Air.
nix build .#packages.aarch64-linux.j773g.installer-kit -o result-kit

# Your host, from your own flake using the package alias above.
nix build .#packages.aarch64-linux.installer-kit -o result-kit
```

You can also build your host kit directly at `nixosConfigurations.my-mac.config.system.build.installer-kit`. [Run a locally built kit](docs/GUIDE.md#run-a-locally-built-kit)

Each board's package namespace also exposes `kernel`, `mesa`, `stage1`, `stage2`, and `beatdropd`. CI builds and verifies the packages on branch pushes. Cachix uploads come from `main` only, with one pinned build per board. Older unreferenced outputs become eligible for garbage collection. CI publishes the installer app and kits together as a GitHub release from `main`. [Cachix retention](https://docs.cachix.org/pins)

Run `nix flake check --all-systems --no-build` to evaluate the flake or `nix flake check` on ARM Linux to run its build checks. [Source pins](docs/SOURCES.md) · [Patch notes](docs/PATCHES.md)

## Credits

- Gravity Linux provides the kernel integration, Graviton bootloader, Python installer, Swift installer interface and Mesa GPU drivers. [Gravity Linux](https://github.com/GravityLinux)
- Asahi Linux developed m1n1, the Apple Silicon bootloader that Graviton forks. [Asahi Linux](https://asahilinux.org/) · [m1n1](https://github.com/AsahiLinux/m1n1)
- Firn contributed packaging, boot code and tests under the original notice `Copyright (c) 2026 Youwes09 and the Firn contributors`. Original kernel patch authors and sign-offs are in its patch history. [Firn](https://github.com/a-rustacean/Firn) · [Patch history](https://github.com/a-rustacean/Firn/commit/9b58444) · [Earlier hardware reports](https://github.com/a-rustacean/Firn/blob/f08e0b81061a5fc49442da213ea30c1e36122775/docs/ISSUES.md)

## License

m1n1x is available under the MIT License. The macOS app uses Gravity’s GPL-2.0-only Swift interface code and includes its license and source. [Full project license](LICENSE) · [Component sources](docs/SOURCES.md)
