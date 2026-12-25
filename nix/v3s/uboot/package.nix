{
  buildUBoot,
  lib,
  debug ? false,
}:
let
  inherit (lib.kernel) freeform yes;

  debugOptions =
    if debug then
      {
        # Wait 2 s for a key.
        BOOTDELAY = freeform "2";
      }
    else
      {
        # Boot at once and ignore the console, since noise on RX could stop it.
        BOOTDELAY = freeform "-2";
        # Printing slows the boot.
        USE_BOOTARGS = yes;
        BOOTARGS = freeform ''"quiet"'';
      };

  options =
    import ./options.nix lib
    // debugOptions
    // {
      # 0x41c00000 is sunxi's ramdisk_addr_r.
      BOOTCOMMAND = freeform ''"load mmc 0:1 0x41c00000 fitImage.itb && bootm 0x41c00000"'';
    };
in
buildUBoot {
  defconfig = "LicheePi_Zero_defconfig";
  filesToInstall = [ "u-boot-sunxi-with-spl.bin" ];
  extraConfig = lib.concatMapAttrsStringSep "\n" (
    name: value: "CONFIG_${name}=${value.tristate or value.freeform}"
  ) options;
  extraMeta.platforms = [ "armv7l-linux" ];
}
