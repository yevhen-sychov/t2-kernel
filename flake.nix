{
  description = "Prebuilt t2linux kernel for MacBookPro16,1";

  # Pinned on its own on purpose: consumers must NOT make this follow their
  # nixpkgs, or the derivation changes and the Cachix build is never hit.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  nixConfig = {
    extra-substituters = [ "https://ysychov-kernerl-t2.cachix.org" ];
    extra-trusted-public-keys = [ "ysychov-kernerl-t2.cachix.org-1:4oK/I9XNNjthovsa+oHue8xFBj7q29yHeE83qq8ca5I=" ];
  };

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      kernel = pkgs.callPackage ./pkgs/linux-t2.nix { };
    in
    {
      packages.${system} = {
        inherit kernel;
        default = kernel;
      };

      # Package set (kernel + its modules) for boot.kernelPackages.
      legacyPackages.${system}.linuxPackages = pkgs.linuxPackagesFor kernel;

      formatter.${system} = pkgs.nixfmt;
    };
}
