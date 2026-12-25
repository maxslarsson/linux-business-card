{ config, pkgs, ... }:
let
  uboot = pkgs.v3s.uboot.override { inherit (config.card) debug; };
in
{
  system.build.sdImage =
    pkgs.runCommand "sd-image"
      {
        nativeBuildInputs = with pkgs; [
          dosfstools
          mtools
          util-linux
        ];
        allowedReferences = [ ];
      }
      ''
        mkdir $out
        cd $out

        # QEMU only takes an SD card whose size is a power of two.
        truncate -s 8M sd.img
        sfdisk sd.img <<EOF
          label: dos
          label-id: 0x76337363
          start=1M, type=e
        EOF

        # The boot ROM reads U-Boot's SPL at 8 KiB.
        dd if=${uboot}/u-boot-sunxi-with-spl.bin of=sd.img bs=1K seek=8 conv=notrunc

        # U-Boot loads fitImage.itb from the partition, which starts at 1 MiB, or sector 2048.
        mkfs.vfat --invariant --offset 2048 -n BOOT sd.img
        mcopy -i sd.img@@1M ${config.system.build.fitImage}/fitImage.itb ::
      '';
}
