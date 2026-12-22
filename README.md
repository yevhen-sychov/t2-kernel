# t2-kernel

Linux + [t2linux patches](https://github.com/t2linux/linux-t2-patches) for a
MacBookPro16,1, kept current and prebuilt by GitHub Actions into Cachix, so
the laptop never compiles a kernel.

## How it stays current

Every day at 04:00 UTC the workflow:

1. runs `update.py`: pins the latest t2linux `main` (patches + hashes), the
   kernel.org release it targets (its `version` file) and its Kconfig list
   (`extra_config`) into `pkgs/`;
2. runs `nix flake update` (nixpkgs toolchain);
3. builds the kernel if that exact build is not in Cachix yet, and pushes it;
4. only then commits to `main`.

So `main` always points at a cached kernel. If the build fails (e.g. a patch
stops applying), nothing is committed and GitHub emails about the failed
run. Run it by hand from the Actions tab ("Run workflow"); a push to `main`
just builds what was pushed.

## Use

```nix
# flake.nix -- do NOT add `inputs.nixpkgs.follows`: the kernel must come from
# this flake's own pinned nixpkgs, or the derivation differs from the cached one.
inputs.t2-kernel.url = "github:yevhen-sychov/t2-kernel";

# NixOS module
boot.kernelPackages = inputs.t2-kernel.legacyPackages.x86_64-linux.linuxPackages;
nix.settings.extra-substituters = [ "https://ysychov-kernerl-t2.cachix.org" ];
nix.settings.extra-trusted-public-keys = [ "ysychov-kernerl-t2.cachix.org-1:4oK/I9XNNjthovsa+oHue8xFBj7q29yHeE83qq8ca5I=" ];
```

Then `nix flake update t2-kernel` + rebuild whenever you want the latest.

## Setup

Repo secret `CACHIX_AUTH_TOKEN`: a write token for the Cachix cache.
