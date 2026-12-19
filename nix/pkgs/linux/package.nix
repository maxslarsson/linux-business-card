args@{ lib, linux_7_3, ... }:
let
  inherit (lib.kernel) module no yes;

  # SoC families from riscv defconfig the card doesn't need. StarFive's prompt is SOC_STARFIVE.
  otherSocs = [
    "ARCH_ANDES"
    "ARCH_ANLOGIC"
    "ARCH_CANAAN"
    "ARCH_ESWIN"
    "ARCH_MICROCHIP"
    "ARCH_SIFIVE"
    "ARCH_SOPHGO"
    "ARCH_SPACEMIT"
    "ARCH_TENSTORRENT"
    "ARCH_THEAD"
    "ARCH_ULTRARISC"
    "SOC_STARFIVE"
  ];
in
# riscv defconfig plus what MixOS needs, minus hardware the card never uses.
linux_7_3.override (old: {
  enableCommonConfig = false;
  autoModules = false;
  # nixpkgs checks these answers by default only on x86 and Arm.
  ignoreConfigErrors = false;
  structuredExtraConfig = {
    CC_OPTIMIZE_FOR_SIZE = yes;

    # Required by MixOS.
    EPOLL = yes;
    EROFS_FS = yes;
    EROFS_FS_BACKED_BY_FILE = yes;
    EROFS_FS_ZIP_LZMA = no;
    EROFS_FS_ZIP_ZSTD = yes;
    EVENTFD = yes;
    FUTEX = yes;
    OVERLAY_FS = module;
    RD_XZ = yes;
    TIMERFD = yes;
    TMPFS = yes;

    # Unused by the card.
    ACPI = no;
    ATA = no;

    # The card's D1s.
    ARCH_SUNXI = yes;
    # QEMU's virt machine and its ns16550 UART, for card-qemu.
    ARCH_VIRT = yes;
    SERIAL_8250_CONSOLE = yes;
    SERIAL_OF_PLATFORM = yes;
  }
  # Off after defconfig resolves, so symbols the D1s shares with them (ERRATA_THEAD) stay on.
  // lib.genAttrs otherSocs (_: no);

  kernelPatches = old.kernelPatches ++ args.kernelPatches or [ ];
})
