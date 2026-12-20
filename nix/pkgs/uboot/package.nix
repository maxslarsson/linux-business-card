{
  buildUBoot,
  lib,
  debug ? false,
  # "v3s", or "virt" for QEMU's virt machine, where card-qemu boots a card SD image with QEMU's device tree in place of the V3s's.
  machine ? "v3s",
}:
let
  # sunxi's ramdisk_addr_r with 64 MiB of DRAM, the end of the load area (include/configs/sunxi-common.h).
  # QEMU's virt machine puts its RAM at the same address, so this fits in the 64 MiB card-qemu gives it too.
  fitAddr = "0x41c00000";

  # Features the card's boot never uses. The bootcmd needs only SD reads, FAT reads, FIT, hush for its &&, and the serial console.
  # These lines follow the defconfig's expanded .config, where turning an option off leaves on what it turned on, so each group lists those too.
  trimConfig = ''
    # UEFI: the card boots a FIT with bootm, never an EFI application.
    # CONFIG_EFI_LOADER is not set
    # Standard boot, distro boot and extlinux scan disks for something to boot. The bootcmd names the one FIT.
    # CONFIG_BOOTSTD is not set
    # CONFIG_DISTRO_DEFAULTS is not set
    # CONFIG_CMD_SYSBOOT is not set
    # DISTRO_DEFAULTS turned these on, and the bootcmd needs them.
    CONFIG_USE_BOOTCOMMAND=y
    CONFIG_HUSH_PARSER=y
    # ext2/ext4: the boot partition is FAT.
    # CONFIG_FS_EXT4 is not set
    # CONFIG_CMD_EXT2 is not set
    # CONFIG_CMD_EXT4 is not set
    # GPT and ISO partition tables: the SD card has an MBR.
    # CONFIG_EFI_PARTITION is not set
    # CONFIG_ISO_PARTITION is not set
    # CONFIG_CMD_GPT is not set
    # The environment comes from the build on every boot, so U-Boot never writes uboot.env to the boot partition. setenv still works until reset.
    # CONFIG_ENV_IS_IN_FAT is not set
    # CONFIG_FAT_WRITE is not set
    # Writes to the SD card: U-Boot only reads it.
    # CONFIG_MMC_WRITE is not set
    # CONFIG_MMC_HW_PARTITIONING is not set
    # Kermit, YMODEM and S-record downloads over the serial console: everything U-Boot loads is on the SD card.
    # CONFIG_CMD_LOADB is not set
    # CONFIG_CMD_LOADS is not set
    # Decompressors: nothing in the FIT is compressed for U-Boot. The zImage unpacks itself and the kernel unpacks the initrd.
    # CONFIG_GZIP is not set
    # CONFIG_LZMA is not set
    # CONFIG_LZ4 is not set
    # CONFIG_LZO is not set
    # CONFIG_BZIP2 is not set
    # CONFIG_ZSTD is not set
    # USB and I2C: the V3s board has no USB or I2C device that U-Boot drives.
    # CONFIG_USB is not set
    # CONFIG_USB_GADGET is not set
    # CONFIG_I2C is not set
    # Device tree overlays, and the symbols they need in U-Boot's own device tree: the FIT has one whole device tree.
    # CONFIG_OF_LIBFDT_OVERLAY is not set
    # SHA-256: the FIT's hashes are CRC32.
    # CONFIG_SHA256 is not set
    # Scripting, environment import and export, other operating systems' boot formats, and other commands nothing runs.
    # CONFIG_CMD_RANDOM is not set
    # CONFIG_CMD_BIND is not set
    # CONFIG_CMD_ITEST is not set
    # CONFIG_CMD_SETEXPR is not set
    # CONFIG_CMD_BLOCK_CACHE is not set
    # CONFIG_CMD_EXPORTENV is not set
    # CONFIG_CMD_IMPORTENV is not set
    # CONFIG_CMD_CYCLIC is not set
    # CONFIG_CMD_SOURCE is not set
    # CONFIG_CMD_XIMG is not set
    # CONFIG_CMD_IMI is not set
    # CONFIG_CMD_ELF is not set
    # CONFIG_BOOTM_PLAN9 is not set
    # CONFIG_BOOTM_RTEMS is not set
    # CONFIG_BOOTM_VXWORKS is not set
    # CONFIG_REGEX is not set
  '';

  # What card.debug changes.
  # A debug build waits 2 s for a key that stops U-Boot at its prompt, prints everything, and passes the kernel no command line, so the kernel uses its built-in earlycon.
  # Otherwise U-Boot boots at once without reading the console, so noise on an unconnected RX pin can't stop it either.
  # It also prints nothing and tells the kernel to be quiet, since the CPU waits out every byte on the 115200 baud console.
  debugConfig =
    if debug then
      ''
        CONFIG_BOOTDELAY=2
      ''
    else
      ''
        CONFIG_BOOTDELAY=-2
        CONFIG_SILENT_CONSOLE=y
        # Linux keeps its console, which U-Boot would otherwise turn off too.
        CONFIG_SILENT_U_BOOT_ONLY=y
        # The SPL's banner and its "Trying to boot from" line. SPL_SILENT_CONSOLE follows SILENT_CONSOLE only when the defconfig sets it.
        # sunxi's SPL still prints "DRAM: 64 MiB".
        # CONFIG_SPL_BANNER_PRINT is not set
        CONFIG_SPL_SILENT_CONSOLE=y
        CONFIG_USE_BOOTARGS=y
        CONFIG_BOOTARGS="quiet"
      '';

  machines = {
    v3s = {
      # The Lichee Pi Zero, U-Boot's V3s reference board.
      defconfig = "LicheePi_Zero_defconfig";
      file = "u-boot-sunxi-with-spl.bin";
      # sunxi has no environment file of its own.
      env = "board/sunxi/sunxi.env";
      kconfig = ''
        CONFIG_BOOTCOMMAND="load mmc 0:1 ${fitAddr} fitImage.itb && bootm ${fitAddr}"
      '';
    };
    virt = {
      defconfig = "qemu_arm_defconfig";
      file = "u-boot.bin";
      env = "board/emulation/qemu-arm/qemu-arm.env";
      kconfig = ''
        # The V3s U-Boot's malloc size. qemu_arm's 16 MiB, under its 16 MiB stack reservation, would leave no room for the FIT at fitAddr.
        CONFIG_SYS_MALLOC_LEN=0x220000
        # qemu_arm's unit tests need GPT, and its preboot runs `usb start`. The card's U-Boot has neither.
        # CONFIG_UNIT_TEST is not set
        CONFIG_PREBOOT=""
        CONFIG_BOOTCOMMAND="load virtio 0:1 ${fitAddr} fitImage.itb && bootm ${fitAddr} ${fitAddr} ''${fdtcontroladdr}"
      '';
    };
  };
  board = machines.${machine};
in
buildUBoot {
  inherit (board) defconfig;
  filesToInstall = [ board.file ];
  extraConfig = trimConfig + debugConfig + board.kconfig;
  # SILENT_CONSOLE silences U-Boot when `silent` is in the environment it starts with.
  preConfigure = lib.optionalString (!debug) "printf '\\nsilent=1\\n' >> ${board.env}";
  extraMeta.platforms = [ "armv7l-linux" ];
}
