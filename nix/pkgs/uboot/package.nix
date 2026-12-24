{
  buildUBoot,
  lib,
  debug ? false,
  # "v3s", or "virt" for QEMU's virt machine, where card-qemu boots the card's SD image.
  machine ? "v3s",
}:
let
  inherit (lib.kernel) freeform no yes;

  # Where U-Boot loads the FIT: sunxi's ramdisk_addr_r with 64 MiB of DRAM. QEMU's virt machine has its RAM at the same address.
  fitAddr = "0x41c00000";

  machines = {
    # The Lichee Pi Zero, U-Boot's V3s reference board.
    v3s = {
      defconfig = "LicheePi_Zero_defconfig";
      file = "u-boot-sunxi-with-spl.bin";
      options.BOOTCOMMAND = "load mmc 0:1 ${fitAddr} fitImage.itb && bootm ${fitAddr}";
    };
    virt = {
      defconfig = "qemu_arm_defconfig";
      file = "u-boot.bin";
      options = {
        # Boots with QEMU's device tree in place of the V3s's.
        BOOTCOMMAND = "load virtio 0:1 ${fitAddr} fitImage.itb && bootm ${fitAddr} ${fitAddr} \${fdtcontroladdr}";
        # The V3s's malloc size. qemu_arm's 16 MiB would leave no room for the FIT.
        SYS_MALLOC_LEN = freeform "0x220000";
        # These need GPT and USB, which options.nix turns off.
        PREBOOT = "";
        UNIT_TEST = no;
      };
    };
  };
  board = machines.${machine};

  debugOptions =
    if debug then
      {
        # Wait 2 s for a key that stops U-Boot at its prompt.
        BOOTDELAY = 2;
      }
    else
      {
        # Boot at once without reading the console, so noise on an unconnected RX pin can't stop it.
        BOOTDELAY = -2;
        # Tell the kernel to be quiet. At 115200 baud, the CPU waits for every byte it prints.
        USE_BOOTARGS = yes;
        BOOTARGS = "quiet";
      };

  options = import ./options.nix lib // board.options // debugOptions;

  # Quotes strings, as Kconfig needs, and leaves numbers and lib.kernel's values as they are.
  toKconfig =
    value: if lib.isAttrs value then value.tristate or value.freeform else builtins.toJSON value;
in
buildUBoot {
  inherit (board) defconfig;
  filesToInstall = [ board.file ];
  extraConfig = lib.concatMapAttrsStringSep "\n" (
    name: value: "CONFIG_${name}=${toKconfig value}"
  ) options;
  extraMeta.platforms = [ "armv7l-linux" ];
}
