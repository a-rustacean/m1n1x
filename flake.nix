{
  description = "m1n1x — bare-metal NixOS for Apple Silicon";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      boards = [
        "j773g"
        "j713"
      ];
      linux = "aarch64-linux";
      pkgs = nixpkgs.legacyPackages.${linux};
      forBoard = lib.genAttrs boards;
      checks = nixos: import ./tests/policy.nix { inherit pkgs nixos; };
    in
    {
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
            self.nixosModules.${board}
            ./examples/minimal/configuration.nix
          ];
        }
      );

      packages.${linux} = forBoard (
        board:
        let
          cfg = self.nixosConfigurations.${board}.config;
          inherit (cfg.system.build) installer-kit;
        in
        # A package at this level must be a derivation for `nix flake check`.
        installer-kit.overrideAttrs (previous: {
          passthru = previous.passthru // cfg.hardware.m1n1x.packages // { inherit installer-kit; };
        })
      );

      checks.${linux} = {
        j773g = checks self.nixosConfigurations.j773g;
        j713 = checks self.nixosConfigurations.j713;
        boot-updater = pkgs.callPackage ./pkgs/m1n1x-boot { };
        kernel-modules = import ./tests/kernel-modules.nix {
          inherit pkgs;
          inherit (self.packages.${linux}.j773g) kernel;
        };
      };

      formatter = lib.genAttrs [ linux "x86_64-linux" "aarch64-darwin" ] (
        system: nixpkgs.legacyPackages.${system}.nixfmt
      );
    };
}
