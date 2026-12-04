{
  description = "m1n1x — bare-metal NixOS for Apple Silicon";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { nixpkgs, ... }:
    let
      inherit (nixpkgs) lib;
      linux = "aarch64-linux";
      pkgs = nixpkgs.legacyPackages.${linux};
      forBoard = lib.genAttrs (builtins.attrNames (import ./modules/boards.nix));

      nixosModules = forBoard (
        board:
        { lib, ... }:
        {
          imports = [ ./modules ];
          hardware.m1n1x.board = lib.mkDefault board;
        }
      );

      nixosConfigurations = forBoard (
        board:
        lib.nixosSystem {
          modules = [
            nixosModules.${board}
            ./examples/minimal/configuration.nix
          ];
        }
      );
    in
    {
      inherit nixosModules nixosConfigurations;

      packages.${linux} = forBoard (
        board:
        let
          cfg = nixosConfigurations.${board}.config;
          inherit (cfg.system.build) installer-kit;
          boardPackages = cfg.hardware.m1n1x.packages // {
            inherit installer-kit;
          };

          # A Cachix pin protects this root and every package output it references.
          cache-root = pkgs.linkFarm "m1n1x-${board}-cache-root" (
            lib.concatLists (
              lib.mapAttrsToList (
                packageName: package:
                map (output: {
                  name = if output == "out" then packageName else "${packageName}-${output}";
                  path = package.${output};
                }) package.outputs
              ) boardPackages
            )
          );
        in
        # A package at this level must be a derivation for `nix flake check`.
        installer-kit.overrideAttrs (previous: {
          passthru = previous.passthru // boardPackages // { inherit cache-root; };
        })
      );

      checks.${linux} =
        lib.mapAttrs (_: nixos: import ./tests/policy.nix { inherit pkgs nixos; }) nixosConfigurations
        // {
          boot-updater = pkgs.callPackage ./pkgs/m1n1x-boot { };
          kernel-modules = import ./tests/kernel-modules.nix {
            inherit pkgs;
            inherit (nixosConfigurations.j773g.config.hardware.m1n1x.packages) kernel;
          };
        };

      formatter = lib.genAttrs [ linux "x86_64-linux" "aarch64-darwin" ] (
        system: nixpkgs.legacyPackages.${system}.nixfmt-tree
      );
    };
}
