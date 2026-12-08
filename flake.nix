{
  description = "Henkan - osu!mania and Etterna map and skin converter";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    {
      packages = nixpkgs.lib.genAttrs [ "x86_64-linux" ] (
        system: rec {
          henkan = nixpkgs.legacyPackages.${system}.callPackage ./packaging/nix/package.nix { };
          henkan-cli = henkan.cli;
          default = henkan;
        }
      );
    };
}
