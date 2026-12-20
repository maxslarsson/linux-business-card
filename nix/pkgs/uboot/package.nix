{ buildUBoot }:
let
  # sunxi's ramdisk_addr_r with 64 MiB of DRAM, the end of the load area (include/configs/sunxi-common.h).
  fitAddr = "0x41c00000";
in
buildUBoot {
  # The Lichee Pi Zero, U-Boot's V3s reference board.
  defconfig = "LicheePi_Zero_defconfig";
  filesToInstall = [ "u-boot-sunxi-with-spl.bin" ];
  extraConfig = ''
    CONFIG_BOOTCOMMAND="load mmc 0:1 ${fitAddr} fitImage.itb && bootm ${fitAddr}"
  '';
  extraMeta.platforms = [ "armv7l-linux" ];
}
