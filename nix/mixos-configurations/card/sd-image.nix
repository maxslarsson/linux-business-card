{ config, pkgs, ... }:
let
  uboot = "${config.system.build.uboot}/u-boot-sunxi-with-spl.bin";
  # The sunxi boot ROM reads the SPL at 8 KiB on SD.
  ubootOffsetKiB = 8;
  # U-Boot's bootcmd loads fitImage.itb from this partition (mmc 0:1).
  bootStartMiB = 1;
in
{
  system.build.uboot = pkgs.v3s.uboot.override { inherit (config.card) debug; };

  system.build.sdImage =
    pkgs.runCommand "sd-image"
      {
        nativeBuildInputs = with pkgs.buildPackages; [
          dosfstools
          mtools
          util-linux
        ];
        # The FIT embeds the store, so skip the reference scan.
        __structuredAttrs = true;
        unsafeDiscardReferences.out = true;
      }
      ''
        fit=${config.system.build.fitImage}/fitImage.itb
        # The FIT rounded up to MiB, plus 1 MiB for the FAT tables and root directory.
        bootSizeMiB=$(( ($(stat -c %s $fit) + 1048575) / 1048576 + 1 ))

        truncate -s $(( ${toString bootStartMiB} + bootSizeMiB ))M sd.img
        sfdisk --no-reread --no-tell-kernel sd.img <<EOF
          label: dos
          label-id: 0x76337363
          start=${toString bootStartMiB}M, size=''${bootSizeMiB}M, type=e, bootable
        EOF

        ubootEnd=$(( ${toString ubootOffsetKiB} * 1024 + $(stat -c %s ${uboot}) ))
        if [ "$ubootEnd" -gt ${toString (bootStartMiB * 1024 * 1024)} ]; then
          echo "U-Boot ends at $ubootEnd, past the boot partition at ${toString bootStartMiB} MiB" >&2
          exit 1
        fi
        dd if=${uboot} of=sd.img bs=1K seek=${toString ubootOffsetKiB} conv=notrunc status=none

        truncate -s ''${bootSizeMiB}M boot.img
        # mkfs.vfat picks FAT12 or FAT16 by size; FAT16 refuses a partition this small.
        mkfs.vfat --invariant -n BOOT boot.img
        cp $fit .
        touch -d 2000-01-01 fitImage.itb
        mcopy -m -i boot.img fitImage.itb ::/fitImage.itb
        dd if=boot.img of=sd.img bs=1M seek=${toString bootStartMiB} conv=notrunc status=none

        install -Dm644 sd.img $out/sd.img
      '';
}
