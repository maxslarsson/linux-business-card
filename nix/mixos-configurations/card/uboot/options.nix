{ lib, debug }:
let
  inherit (lib.kernel) freeform no yes;

  # sunxi's ramdisk_addr_r.
  fitAddr = "0x41c00000";
  # Where to find the FIT: in RAM after a FEL boot, on the SD card, or in SPI flash.
  bootOrder = [
    "test -n $fel_booted && bootm ${fitAddr}"
    "load mmc 0:1 ${fitAddr} fitImage.itb && bootm ${fitAddr}"
    # Flash has no file sizes, so read the FIT's header to get its size.
    (lib.concatStringsSep " && " [
      "sf probe"
      "sf read ${fitAddr} 0x80000 0x40"
      "fdt addr ${fitAddr}"
      "fdt header get fitsize totalsize"
      "sf read ${fitAddr} 0x80000 $fitsize"
      "bootm ${fitAddr}"
    ])
  ];

  # Features the card doesn't use.
  disabled = lib.genAttrs [
    # Other ways to boot.
    "BOOTSTD"
    "CMD_SYSBOOT"
    "DISTRO_DEFAULTS"
    "EFI_LOADER"
    "BOOTM_PLAN9"
    "BOOTM_RTEMS"
    "BOOTM_VXWORKS"

    # Other filesystems and partition tables.
    "CMD_EXT2"
    "CMD_EXT4"
    "FS_EXT4"
    "CMD_GPT"
    "EFI_PARTITION"
    "ISO_PARTITION"

    # Saving settings, and writing to the SD card.
    "ENV_IS_IN_FAT"
    "ENV_IS_IN_SPI_FLASH"
    "FAT_WRITE"
    "MMC_HW_PARTITIONING"
    "MMC_WRITE"

    # Hardware.
    "I2C"
    "USB"

    # FIT features.
    "GZIP"
    "OF_LIBFDT_OVERLAY"
    "SHA256"

    # Commands.
    "CMD_BIND"
    "CMD_BLOCK_CACHE"
    "CMD_CYCLIC"
    "CMD_ELF"
    "CMD_EXPORTENV"
    "CMD_IMI"
    "CMD_IMPORTENV"
    "CMD_ITEST"
    "CMD_LOADB"
    "CMD_LOADS"
    "CMD_RANDOM"
    "CMD_SETEXPR"
    "CMD_SOURCE"
    "CMD_XIMG"
    "REGEX"
  ] (_: no);

  enabled = {
    BOOTCOMMAND = freeform ''"${lib.concatStringsSep "; " bootOrder}"'';
    # Boot at once, unless a key is held.
    BOOTDELAY = freeform "0";
    # Printing slows the boot.
    USE_BOOTARGS = yes;
    BOOTARGS = freeform ''"quiet"'';

    # SPI flash.
    DEVICE_TREE_INCLUDES = freeform ''"${./spi-flash.dtsi}"'';
    DM_SPI_FLASH = yes;
    MTD = yes;
    SPI = yes;
    SPI_FLASH_WINBOND = yes;
    SPL_SPI_SUNXI = yes;
  };

  debugOptions = {
    # Wait 2 s for a key.
    BOOTDELAY = freeform "2";
    # Let the kernel print its log.
    USE_BOOTARGS = no;
  };
in
disabled // enabled // lib.optionalAttrs debug debugOptions
