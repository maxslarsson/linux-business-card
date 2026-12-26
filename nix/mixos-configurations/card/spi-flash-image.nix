{ config, pkgs, ... }:
{
  # What the write-spi-flash apps write, for QEMU.
  system.build.spiFlashImage = pkgs.runCommand "spi-flash-image" { allowedReferences = [ ]; } ''
    mkdir $out
    cd $out

    # Erased flash is all ones.
    head -c 8M /dev/zero | tr '\0' '\377' > flash.img
    dd if=${config.system.build.uboot}/u-boot-sunxi-with-spl.bin of=flash.img conv=notrunc
    dd if=${config.system.build.fitImage}/fitImage.itb of=flash.img bs=512K seek=1 conv=notrunc
  '';
}
