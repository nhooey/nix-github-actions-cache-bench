{
  description = "Benchmark of free GitHub Actions Nix caches: the dev shell for rendering, running and scoring the bench. The fixture builds live in the separate fixtures/ flake.";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    systems.url = "github:nix-systems/default";
  };

  outputs =
    inputs@{
      flake-parts,
      systems,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = import systems;

      # Partition development-only outputs (`checks`, `devShells`, `formatter`)
      # into `./dev`, keeping dev-only inputs (`devshell`, `treefmt-nix`) out
      # of the root `flake.lock` for downstream consumers.
      imports = [
        inputs.flake-parts.flakeModules.partitions
      ];

      partitionedAttrs = {
        checks = "dev";
        devShells = "dev";
        formatter = "dev";
      };

      partitions.dev = {
        extraInputsFlake = ./dev;
        module = {
          imports = [
            ./dev/flake-module.nix
          ];
        };
      };
    };
}
