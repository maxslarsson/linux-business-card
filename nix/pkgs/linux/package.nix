args@{
  buildLinux,
  lib,
  linuxManualConfig,
  linux_7_3,
  ...
}:
let
  inherit (lib.kernel) freeform no yes;

  source = {
    inherit (linux_7_3) version src modDirVersion;
    kernelPatches = args.kernelPatches or [ ];
  };

  # tinyconfig plus only what the V3s needs to boot MixOS to a shell on its serial console.
  structuredExtraConfig = {
    # The V3s's Cortex-A7. tinyconfig is for a Cortex-M, which has no MMU.
    MMU = yes;
    VFP = yes;
    NEON = yes;
    # The A7 has its L2 cache built in.
    CACHE_L2X0 = no;

    # The V3s is one of the sun8i SoCs, which ARCH_SUNXI turns on along with every other Allwinner family.
    ARCH_SUNXI = yes;
    MACH_SUN4I = no;
    MACH_SUN5I = no;
    MACH_SUN6I = no;
    MACH_SUN7I = no;
    MACH_SUN9I = no;
    # Clock drivers for everything but the V3s.
    CLK_SUNXI = no;
    SUN20I_D1_CCU = no;
    SUN20I_D1_R_CCU = no;
    SUN6I_RTC_CCU = no;
    SUN8I_A23_CCU = no;
    SUN8I_A33_CCU = no;
    SUN8I_A83T_CCU = no;
    SUN8I_DE2_CCU = no;
    SUN8I_H3_CCU = no;
    SUN8I_R40_CCU = no;
    SUN8I_R_CCU = no;
    # Pin controllers for everything but the V3s.
    PINCTRL_SUN20I_D1 = no;
    PINCTRL_SUN4I_A10 = no;
    PINCTRL_SUN8I_A23 = no;
    PINCTRL_SUN8I_A23_R = no;
    PINCTRL_SUN8I_A33 = no;
    PINCTRL_SUN8I_A83T = no;
    PINCTRL_SUN8I_A83T_R = no;
    PINCTRL_SUN8I_H3 = no;
    PINCTRL_SUN8I_H3_R = no;
    GPIO_CDEV = no;
    # The bus to Allwinner's power management chips, which the V3s doesn't have.
    SUNXI_RSB = no;
    # The V3s's clock controller takes its 32 kHz clock from the RTC driver. Nothing uses the RTC itself.
    RTC_CLASS = yes;
    RTC_HCTOSYS = no;
    RTC_SYSTOHC = no;
    RTC_INTF_DEV = no;
    RTC_INTF_PROC = no;
    RTC_INTF_SYSFS = no;
    RTC_NVMEM = no;

    # The serial console. U-Boot's `quiet` replaces this command line unless card.debug is on.
    CMDLINE = freeform "earlycon";
    PRINTK = yes;
    LOG_BUF_SHIFT = freeform "14";
    TTY = yes;
    SERIAL_8250 = yes;
    SERIAL_8250_CONSOLE = yes;
    SERIAL_8250_DW = yes;
    # Probing for these takes time at boot.
    SERIAL_8250_16550A_VARIANTS = no;
    LDISC_AUTOLOAD = no;
    LEGACY_PTYS = no;
    UNIX98_PTYS = no;
    VT = no;

    # QEMU's virt machine and its UART, for card-qemu.
    ARCH_VIRT = yes;
    SERIAL_AMBA_PL011 = yes;
    SERIAL_AMBA_PL011_CONSOLE = yes;

    # gzip unpacks much faster than tinyconfig's xz.
    KERNEL_GZIP = yes;

    # The initrd, which MixOS compresses with xz.
    BLK_DEV_INITRD = yes;
    RD_BZIP2 = no;
    RD_GZIP = no;
    RD_LZ4 = no;
    RD_LZMA = no;
    RD_LZO = no;
    RD_ZSTD = no;
    # xz's filters for machine code, which neither the initrd nor the erofs image uses.
    XZ_DEC_ARM = no;
    XZ_DEC_ARM64 = no;
    XZ_DEC_ARMTHUMB = no;
    XZ_DEC_POWERPC = no;
    XZ_DEC_RISCV = no;
    XZ_DEC_SPARC = no;
    XZ_DEC_X86 = no;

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
    PROC_PAGE_MONITOR = no;
    SYSFS = yes;
    TIMERFD = yes;
    TMPFS = yes;
    TMPFS_XATTR = yes;

    # The erofs image that holds the store. erofs needs the block layer, but the image is a file in the initrd, so there are no disks.
    BLOCK = yes;
    MISC_FILESYSTEMS = yes;
    EROFS_FS = yes;
    EROFS_FS_XATTR = no;
    BLK_DEV = no;
    BLOCK_LEGACY_AUTOLOAD = no;
    MQ_IOSCHED_DEADLINE = no;
    MQ_IOSCHED_KYBER = no;
    PARTITION_ADVANCED = yes;
    EFI_PARTITION = no;
    MSDOS_PARTITION = no;

    COMPACTION = no;
    SWAP = no;
  };
in
# buildLinux only writes the .config. It always installs modules, so it can't build a kernel without them.
linuxManualConfig (
  source
  // {
    inherit
      (buildLinux (
        source
        // {
          inherit structuredExtraConfig;
          defconfig = "tinyconfig";
          enableCommonConfig = false;
          # Fail when an option doesn't exist or doesn't take effect. buildLinux only warns on 32-bit ARM.
          ignoreConfigErrors = false;
        }
      ))
      configfile
      ;
  }
)
