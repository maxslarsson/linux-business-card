# Features the card's boot doesn't use. It only reads one FIT from a FAT partition on the SD card and boots it.
lib:
lib.genAttrs [
  # Other ways to find something to boot, and other systems' boot formats.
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

  # Writing to the SD card, including saving the environment there.
  "ENV_IS_IN_FAT"
  "FAT_WRITE"
  "MMC_HW_PARTITIONING"
  "MMC_WRITE"

  # Hardware the board doesn't use.
  "I2C"
  "USB"

  # FIT features: compression, SHA-256 (the hashes are CRC32), and device tree overlays.
  "GZIP"
  "OF_LIBFDT_OVERLAY"
  "SHA256"

  # Commands nothing runs, and the regular expressions they use.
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
