{
  description = "m1n1x — bare-metal NixOS for Apple Silicon";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { nixpkgs, ... }:
    let
      inherit (nixpkgs) lib;
      linux = "aarch64-linux";
      pkgs = nixpkgs.legacyPackages.${linux};
      boards = import ./modules/boards.nix;
      kitBoards = lib.filterAttrs (_: board: board ? radio) boards;
      forBoard = lib.genAttrs (builtins.attrNames boards);
      forKit = lib.genAttrs (builtins.attrNames kitBoards);

      nixosModules = forBoard (
        board:
        { lib, ... }:
        {
          imports = [ ./modules ];
          hardware.m1n1x.board = lib.mkDefault board;
        }
      );

      nixosConfigurations = forKit (
        board:
        lib.nixosSystem {
          modules = [
            nixosModules.${board}
            ./examples/minimal/configuration.nix
          ];
        }
      );

      hardwarePackages = nixosConfigurations.j773g.config.hardware.m1n1x.packages;
      cache-root = pkgs.linkFarm "m1n1x-hardware-cache-root" (
        lib.mapAttrsToList (name: path: { inherit name path; }) (
          hardwarePackages // { kernel-modules = hardwarePackages.kernel.modules; }
        )
      );
    in
    {
      inherit nixosModules nixosConfigurations;

      packages.${linux} = forKit (
        board:
        let
          cfg = nixosConfigurations.${board}.config;
          inherit (cfg.system.build) installer-kit;
          boardPackages = cfg.hardware.m1n1x.packages // {
            inherit installer-kit;
          };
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
            inherit boards pkgs;
            inherit (nixosConfigurations.j773g.config.hardware.m1n1x.packages) kernel;
          };
        };

      formatter = lib.genAttrs [ linux "x86_64-linux" "aarch64-darwin" ] (
        system: nixpkgs.legacyPackages.${system}.nixfmt-tree
      );
    };
}
