# Linux + t2linux patches for a MacBookPro16,1 (T2), prebuilt by CI into Cachix.
#
# Everything comes from t2linux/linux-t2-patches, synced daily by ../update.py:
#   * patches.json  -- the pinned patch commit + per-patch hashes, and the
#                      kernel.org release t2linux targets (its `version` file)
#   * extra_config  -- t2linux's own Kconfig list, verbatim
# So the kernel is always the exact version the patches were made for, and
# never depends on which linux_* attributes nixpkgs still carries.
#
# Not nixos-hardware's linux-t2: its patch set still uses the old applesmc
# stack and lacks the MacBookPro16,1 dGPU and BCM4364 Wi-Fi patches.
{
  lib,
  buildLinux,
  fetchurl,
  kernelPatches,
}:

let
  patchset = lib.importJSON ./patches.json;
  inherit (patchset.kernel) version;

  # CONFIG_FOO=m -> FOO = option module. `option` makes each one optional, so
  # a symbol that does not exist in this kernel (or this arch) is dropped
  # instead of failing the build; mkForce lets t2linux's value win over
  # nixpkgs' common-config where the two disagree.
  answers = with lib.kernel; {
    y = yes;
    m = module;
    n = no;
  };
  extraConfig = lib.listToAttrs (
    lib.concatMap (
      line:
      let
        m = builtins.match "CONFIG_([A-Za-z0-9_]+)=([ymn])[[:space:]]*" line;
      in
      lib.optional (m != null) {
        name = builtins.elemAt m 0;
        value = lib.mkForce (lib.kernel.option answers.${builtins.elemAt m 1});
      }
    ) (lib.splitString "\n" (builtins.readFile ./extra_config))
  );
in
buildLinux {
  pname = "linux-t2";
  inherit version;
  src = fetchurl { inherit (patchset.kernel) url hash; };

  kernelPatches = [
    # what nixpkgs' own linux_* kernels carry
    kernelPatches.bridge_stp_helper
    kernelPatches.request_key_helper
  ]
  ++ map (p: {
    inherit (p) name;
    patch = fetchurl {
      inherit (p) name hash;
      url = patchset.base_url + p.name;
    };
  }) patchset.patches;

  structuredExtraConfig = extraConfig;

  extraMeta = {
    branch = lib.versions.majorMinor version;
    description = "Linux ${version} with t2linux patches (${builtins.substring 0 12 patchset.rev})";
  };
}
