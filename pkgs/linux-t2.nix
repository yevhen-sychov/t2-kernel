# linux_7_3 + t2linux patches for MacBookPro16,1, prebuilt by CI into Cachix.
#
# Not nixos-hardware's linux-t2: its generic.nix still targets the old
# applesmc stack, while the patch set in ./patches.json (pinned t2linux
# commit + hashes) replaced it with macsmc and apple-bce with t2bce_*. The
# Kconfig list mirrors t2linux's own distro kernel build
# (T2-Debian-and-Ubuntu-Kernel build.sh).
#
# Bumping: when moving to the next kernel, change linux_7_3 below and
# regenerate patches.json from the t2linux commit that targets it.
{
  lib,
  fetchurl,
  linux_7_3,
}:

let
  patchset = lib.importJSON ./patches.json;
in
linux_7_3.override {
  kernelPatches = map (p: {
    inherit (p) name;
    patch = fetchurl {
      inherit (p) name hash;
      url = patchset.base_url + p.name;
    };
  }) patchset.patches;
  structuredExtraConfig = with lib.kernel; {
    STAGING = yes;
    T2BCE_CORE = module;
    T2BCE_DMA = module;
    T2BCE_VHCI = module;
    T2BCE_AUDIO = module;
    T2BCE_AVE = module;
    MFD_MACSMC_CORE = module;
    MACSMC_ACPI = module;
    MACSMC_WDT = module;
    MACSMC_LIGHT = module;
    MACSMC_ACCEL = module;
    MACSMC_POWER = module;
    RTC_DRV_MACSMC = module;
    LEDS_MACSMC = module;
    SENSORS_MACSMC_HWMON = module;
    APPLE_GMUX = module;
    APFS_FS = module;
    BRCMFMAC = module;
    BT_BCM = module;
    BT_HCIBCM4377 = module;
    BT_HCIUART = module;
    BT_HCIUART_BCM = yes;
    HID_APPLE = module;
    HID_APPLETB_BL = module;
    HID_APPLETB_KBD = module;
    HID_MAGICMOUSE = module;
    DRM_APPLETBDRM = module;
    HID_SENSOR_ALS = module;
  };
}
