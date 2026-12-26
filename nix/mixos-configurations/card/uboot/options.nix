lib:
let
  inherit (lib.kernel) freeform no yes;

  # sunxi's ramdisk_addr_r.
  fitAddr = "0x41c00000";
  # Where to find the FIT: in RAM after a FEL boot, or in SPI flash.
  bootOrder = [
    "test -n $fel_booted && setenv bootargs earlycon && bootm ${fitAddr}"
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
    "BOOTM_PLAN9"
    "BOOTM_RTEMS"
    "BOOTM_VXWORKS"

    # Filesystems and partition tables.
    "CMD_EXT2"
    "CMD_EXT4"
    "CMD_FAT"
    "CMD_FS_GENERIC"
    "FS_EXT4"
    "FS_FAT"
    "CMD_GPT"
    "DOS_PARTITION"
    "EFI_PARTITION"
    "ISO_PARTITION"

    # Saving settings.
    "ENV_IS_IN_FAT"
    "ENV_IS_IN_SPI_FLASH"

    # Hardware.
    "I2C"
    "MMC"
    "SYSRESET"
    "USB"
    "WDT"

    # FIT features.
    "FIT_PRINT"
    "GZIP"
    "OF_LIBFDT_OVERLAY"
    "SHA256"

    # Startup messages.
    "DISPLAY_BOARDINFO"
    "DISPLAY_CPUINFO"

    # Commands.
    "CMD_BIND"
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
    SPL_SILENT_CONSOLE = yes;
    SYS_CONSOLE_INFO_QUIET = yes;

    # SPI flash.
    DEVICE_TREE_INCLUDES = freeform ''"${./spi-flash.dtsi}"'';
    DM_SPI_FLASH = yes;
    MTD = yes;
    SPI = yes;
    SPI_FLASH_WINBOND = yes;
    SPL_SPI_SUNXI = yes;
  };
in
disabled // enabled
