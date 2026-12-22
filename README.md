# t2-kernel

Linux 7.3 + [t2linux patches](https://github.com/t2linux/linux-t2-patches)
for a MacBookPro16,1, built by GitHub Actions and pushed to Cachix so the
laptop never compiles it.

## Use

```nix
# flake.nix -- do NOT add `inputs.nixpkgs.follows`: the kernel must come from
# this flake's own pinned nixpkgs, or the derivation differs from the cached one.
inputs.t2-kernel.url = "github:OWNER/t2-kernel";

# NixOS module
boot.kernelPackages = inputs.t2-kernel.legacyPackages.x86_64-linux.linuxPackages;
nix.settings.extra-substituters = [ "https://ysychov-kernerl-t2.cachix.org" ];
nix.settings.extra-trusted-public-keys = [ "ysychov-kernerl-t2.cachix.org-1:4oK/I9XNNjthovsa+oHue8xFBj7q29yHeE83qq8ca5I=" ];
```

## Setup

Repo secret `CACHIX_AUTH_TOKEN`: a write token for the Cachix cache.

## Bumping

- Patches/kernel: edit `pkgs/linux-t2.nix` / regenerate `pkgs/patches.json`.
- nixpkgs: `nix flake update`. This rebuilds the kernel whenever the
  toolchain changed, so only bump when needed.

Push to `main` (or run the workflow manually); wait for the build to go
green, then `nix flake update t2-kernel` in the consumer.
