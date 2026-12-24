# What the V3s needs on top of tinyconfig to boot MixOS to a shell on its serial console.
lib:
let
  inherit (lib.kernel) freeform no yes;
in
{
  # The V3s, an Allwinner sun8i chip with a Cortex-A7. tinyconfig is for a Cortex-M, which has no MMU.
  ARCH_SUNXI = yes;
  MMU = yes;
  NEON = yes;
  VFP = yes;
  # The V3s's clock controller takes its 32 kHz clock from the RTC driver.
  RTC_CLASS = yes;
  # Every Allwinner kernel has the SRAM driver, which prints an error at boot without this.
  MFD_SYSCON = yes;

  # QEMU's virt machine and its UART, for card-qemu.
  ARCH_VIRT = yes;
  SERIAL_AMBA_PL011 = yes;
  SERIAL_AMBA_PL011_CONSOLE = yes;

  # The serial console. U-Boot's `quiet` replaces this command line unless card.debug is on.
  CMDLINE = freeform "earlycon";
  LOG_BUF_SHIFT = freeform "14";
  PRINTK = yes;
  SERIAL_8250 = yes;
  SERIAL_8250_CONSOLE = yes;
  SERIAL_8250_DW = yes;
  TTY = yes;

  # gzip unpacks the kernel much faster than tinyconfig's xz.
  KERNEL_GZIP = yes;

  # The initrd, and the erofs image in it that holds the store. erofs needs the block layer, even with no disks.
  BLK_DEV_INITRD = yes;
  BLOCK = yes;
  EROFS_FS = yes;
  MISC_FILESYSTEMS = yes;
  # Only here so that the partition tables can be turned off below.
  PARTITION_ADVANCED = yes;

  # MixOS and busybox.
  BINFMT_SCRIPT = yes;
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
# The options above turn these on by default, and the card uses none of them.
// lib.genAttrs [
  # Other Allwinner chips, and their clocks and pins.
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

  # Hardware the V3s doesn't have: a separate L2 cache controller, and the bus to Allwinner's power management chips.
  "CACHE_L2X0"
  "SUNXI_RSB"

  # The RTC as a clock, and GPIOs from userspace.
  "RTC_HCTOSYS"
  "RTC_SYSTOHC"
  "RTC_INTF_DEV"
  "RTC_INTF_PROC"
  "RTC_INTF_SYSFS"
  "RTC_NVMEM"
  "GPIO_CDEV"

  # Terminal features the serial console doesn't need, and UART variants that take time to probe for at boot.
  "LDISC_AUTOLOAD"
  "LEGACY_PTYS"
  "SERIAL_8250_16550A_VARIANTS"
  "UNIX98_PTYS"
  "VT"

  # Initrd formats other than MixOS's xz, and xz's filters for machine code.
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

  # Memory and filesystem features.
  "COMPACTION"
  "EROFS_FS_XATTR"
  "PROC_PAGE_MONITOR"
  "SWAP"
] (_: no)
