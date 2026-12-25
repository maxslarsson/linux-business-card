# Features the card doesn't use.
lib:
lib.genAttrs [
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
] (_: lib.kernel.no)
