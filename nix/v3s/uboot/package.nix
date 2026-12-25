{
  buildUBoot,
  lib,
  debug ? false,
}:
let
  inherit (lib.kernel) freeform yes;

  debugOptions =
    if debug then
      {
        # Wait 2 s for a key that stops U-Boot at its prompt.
        BOOTDELAY = freeform "2";
      }
    else
      {
        # Boot at once without reading the console, so noise on an unconnected RX pin can't stop it.
        BOOTDELAY = freeform "-2";
        # Tell the kernel to be quiet. At 115200 baud, the CPU waits for every byte it prints.
        USE_BOOTARGS = yes;
        BOOTARGS = freeform ''"quiet"'';
      };

  options =
    import ./options.nix lib
    // debugOptions
    // {
      # 0x41c00000 is sunxi's ramdisk_addr_r with 64 MiB of DRAM.
      BOOTCOMMAND = freeform ''"load mmc 0:1 0x41c00000 fitImage.itb && bootm 0x41c00000"'';
    };
in
buildUBoot {
  # The Lichee Pi Zero, U-Boot's V3s reference board.
  defconfig = "LicheePi_Zero_defconfig";
  filesToInstall = [ "u-boot-sunxi-with-spl.bin" ];
  extraConfig = lib.concatMapAttrsStringSep "\n" (
    name: value: "CONFIG_${name}=${value.tristate or value.freeform}"
  ) options;
  extraMeta.platforms = [ "armv7l-linux" ];
}
