{
  description = "Prebuilt t2linux kernel for MacBookPro16,1";

  # Pinned on its own on purpose: consumers must NOT make this follow their
  # nixpkgs, or the derivation changes and the Cachix build is never hit.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  nixConfig = {
    extra-substituters = [ "https://ysychov-kernel-t2.cachix.org" ];
    extra-trusted-public-keys = [ "ysychov-kernel-t2.cachix.org-1:i1NqVFwdPWwrYL6NJbgTLgYwRz5wVPqgfMH8cuWOve8=" ];
  };

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      # Not callPackage: that would wrap the result in an `override` for this
      # file's arguments, while NixOS calls kernel.override { features = ...; }
      # expecting the kernel's own.
      kernel = import ./pkgs/linux-t2.nix {
        inherit (pkgs) lib buildLinux fetchurl;
        inherit (pkgs.linuxKernel) kernelPatches;
      };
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
