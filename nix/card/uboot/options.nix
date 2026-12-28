lib:
let
  inherit (lib.kernel) freeform no yes;

  # Features the card doesn't use.
  unused = lib.genAttrs [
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
    "USB"

    # FIT features.
    "GZIP"
    "OF_LIBFDT_OVERLAY"
    "SHA256"

    # Commands.
    "CMD_BIND"
    "CMD_CYCLIC"
    "CMD_ELF"
    "CMD_EXPORTENV"
    "CMD_FDT"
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
in
unused
// {
  # Boot at once, unless a key is held.
  BOOTDELAY = freeform "0";
  # Printing slows the boot.
  USE_BOOTARGS = yes;
  BOOTARGS = freeform ''"quiet"'';
  DISPLAY_BOARDINFO = no;
  DISPLAY_CPUINFO = no;
  FIT_PRINT = no;
  SPL_SILENT_CONSOLE = yes;
  SYS_CONSOLE_INFO_QUIET = yes;
  # U-Boot only prints that it isn't starting the watchdog. SYSRESET needs WDT,
  # but `reset` works without them.
  SYSRESET = no;
  WDT = no;

  # SPI flash.
  DEVICE_TREE_INCLUDES = freeform ''"${./spi-flash.dtsi}"'';
  MTD = yes;
  SPI = yes;
  SPI_FLASH_WINBOND = yes;
  SPL_SPI_SUNXI = yes;
}
