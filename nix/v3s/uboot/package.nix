{
  buildUBoot,
  lib,
  debug ? false,
}:
let
  inherit (lib.kernel) freeform no yes;

  debugOptions = {
    # Wait 2 s for a key.
    BOOTDELAY = freeform "2";
    # Let the kernel print its log.
    USE_BOOTARGS = no;
  };

  # sunxi's ramdisk_addr_r.
  fitAddr = "0x41c00000";
  # Where to find the FIT: in RAM after a FEL boot, on the SD card, or in SPI flash.
  bootOrder = [
    "test -n $fel_booted && bootm ${fitAddr}"
    "load mmc 0:1 ${fitAddr} fitImage.itb && bootm ${fitAddr}"
    "sf probe && sf read ${fitAddr} 0x80000 0x400000 && bootm ${fitAddr}"
  ];

  options =
    import ./options.nix lib
    // {
      BOOTCOMMAND = freeform ''"${lib.concatStringsSep "; " bootOrder}"'';
      # Boot at once and ignore the console, since noise on RX could stop it.
      BOOTDELAY = freeform "-2";
      # Printing slows the boot.
      USE_BOOTARGS = yes;
      BOOTARGS = freeform ''"quiet"'';

      # SPI flash.
      DEVICE_TREE_INCLUDES = freeform ''"spi-flash.dtsi"'';
      DM_SPI_FLASH = yes;
      MTD = yes;
      SPI = yes;
      SPI_FLASH_WINBOND = yes;
      SPL_SPI_SUNXI = yes;
    }
    // lib.optionalAttrs debug debugOptions;
in
buildUBoot {
  defconfig = "LicheePi_Zero_defconfig";
  prePatch = "cp ${./spi-flash.dtsi} arch/arm/dts/spi-flash.dtsi";
  filesToInstall = [ "u-boot-sunxi-with-spl.bin" ];
  extraConfig = lib.concatMapAttrsStringSep "\n" (
    name: value: "CONFIG_${name}=${value.tristate or value.freeform}"
  ) options;
  extraMeta.platforms = [ "armv7l-linux" ];
}
