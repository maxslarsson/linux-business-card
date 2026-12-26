# What the card needs on top of tinyconfig.
lib:
let
  inherit (lib.kernel) freeform no yes;
in
{
  # The V3s. tinyconfig is for a chip without an MMU.
  ARCH_SUNXI = yes;
  MMU = yes;
  NEON = yes;
  VFP = yes;
  # The clock controller needs the RTC driver.
  RTC_CLASS = yes;
  # Without this, the SRAM driver prints an error at boot.
  MFD_SYSCON = yes;

  # The serial console. U-Boot replaces CMDLINE with `quiet` unless card.debug is on.
  CMDLINE = freeform "earlycon";
  LOG_BUF_SHIFT = freeform "14";
  PRINTK = yes;
  SERIAL_8250 = yes;
  SERIAL_8250_CONSOLE = yes;
  SERIAL_8250_DW = yes;
  TTY = yes;

  # SPI flash.
  DMADEVICES = yes;
  DMA_SUN6I = yes;
  MTD = yes;
  MTD_SPI_NOR = yes;
  SPI = yes;
  SPI_SUN6I = yes;

  # Linux reboots the V3s with its watchdog.
  SUNXI_WATCHDOG = yes;
  WATCHDOG = yes;

  # Unpacks much faster than xz.
  KERNEL_GZIP = yes;

  # The initrd and the erofs image in it, which needs BLOCK.
  BLK_DEV_INITRD = yes;
  BLOCK = yes;
  EROFS_FS = yes;
  MISC_FILESYSTEMS = yes;
  # Lets us turn off the partition tables below.
  PARTITION_ADVANCED = yes;

  # MixOS and busybox.
  BINFMT_SCRIPT = yes;
  # Without this, musl's sleep returns at once on 32-bit ARM.
  COMPAT_32BIT_TIME = yes;
  DEVTMPFS = yes;
  EPOLL = yes;
  EVENTFD = yes;
  FILE_LOCKING = yes;
  FUTEX = yes;
  OVERLAY_FS = yes;
  PROC_FS = yes;
  SYSFS = yes;
  TIMERFD = yes;
  TMPFS = yes;
  TMPFS_XATTR = yes;
}
# On by default, but unused.
// lib.genAttrs [
  # Other Allwinner chips.
  "MACH_SUN4I"
  "MACH_SUN5I"
  "MACH_SUN6I"
  "MACH_SUN7I"
  "MACH_SUN9I"
  "CLK_SUNXI"
  "SUN20I_D1_CCU"
  "SUN20I_D1_R_CCU"
  "SUN6I_RTC_CCU"
  "SUN8I_A23_CCU"
  "SUN8I_A33_CCU"
  "SUN8I_A83T_CCU"
  "SUN8I_DE2_CCU"
  "SUN8I_H3_CCU"
  "SUN8I_R40_CCU"
  "SUN8I_R_CCU"
  "PINCTRL_SUN20I_D1"
  "PINCTRL_SUN4I_A10"
  "PINCTRL_SUN8I_A23"
  "PINCTRL_SUN8I_A23_R"
  "PINCTRL_SUN8I_A33"
  "PINCTRL_SUN8I_A83T"
  "PINCTRL_SUN8I_A83T_R"
  "PINCTRL_SUN8I_H3"
  "PINCTRL_SUN8I_H3_R"

  # Hardware the V3s doesn't have.
  "CACHE_L2X0"
  "SUNXI_RSB"

  # RTC and GPIO interfaces.
  "RTC_HCTOSYS"
  "RTC_SYSTOHC"
  "RTC_INTF_DEV"
  "RTC_INTF_PROC"
  "RTC_INTF_SYSFS"
  "RTC_NVMEM"
  "GPIO_CDEV"

  # Terminal features, and slow UART probing.
  "LDISC_AUTOLOAD"
  "LEGACY_PTYS"
  "SERIAL_8250_16550A_VARIANTS"
  "UNIX98_PTYS"
  "VT"

  # Other initrd formats and xz filters.
  "RD_BZIP2"
  "RD_GZIP"
  "RD_LZ4"
  "RD_LZMA"
  "RD_LZO"
  "RD_ZSTD"
  "XZ_DEC_ARM"
  "XZ_DEC_ARM64"
  "XZ_DEC_ARMTHUMB"
  "XZ_DEC_POWERPC"
  "XZ_DEC_RISCV"
  "XZ_DEC_SPARC"
  "XZ_DEC_X86"

  # Disks.
  "BLK_DEV"
  "BLOCK_LEGACY_AUTOLOAD"
  "EFI_PARTITION"
  "MQ_IOSCHED_DEADLINE"
  "MQ_IOSCHED_KYBER"
  "MSDOS_PARTITION"

  # Memory and filesystems.
  "COMPACTION"
  "EROFS_FS_XATTR"
  "PROC_PAGE_MONITOR"
  "SWAP"
] (_: no)
