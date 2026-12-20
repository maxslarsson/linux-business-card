{ config, pkgs, ... }:
let
  inherit (config.boot.kernelPackages) kernel;
  # sunxi's kernel_addr_r with 64 MiB of DRAM. The zImage unpacks itself from here to the start of RAM.
  kernelAddr = "0x41000000";
  # MixOS's xz cpio, which the kernel unpacks itself.
  initrd = "${config.system.build.initrd}/initrd";
  its = pkgs.writeText "fitImage.its" ''
    /dts-v1/;

    / {
      description = "FIT image with kernel, initrd and DTB";
      #address-cells = <1>;

      images {
        kernel {
          description = "kernel";
          data = /incbin/("${kernel}/zImage");
          type = "kernel";
          load = <${kernelAddr}>;
          entry = <${kernelAddr}>;
          arch = "arm";
          os = "linux";
          compression = "none";
          hash { algo = "crc32"; };
        };

        fdt-0 {
          description = "dtb";
          data = /incbin/("${kernel}/dtbs/sun8i-v3s-licheepi-zero.dtb");
          type = "flat_dt";
          arch = "arm";
          compression = "none";
          hash { algo = "crc32"; };
        };

        initrd {
          description = "initrd";
          data = /incbin/("${initrd}");
          type = "ramdisk";
          arch = "arm";
          os = "linux";
          compression = "none";
          hash { algo = "crc32"; };
        };
      };

      configurations {
        default = "sun8i-v3s-licheepi-zero";

        sun8i-v3s-licheepi-zero {
          description = "sun8i-v3s-licheepi-zero";
          kernel = "kernel";
          fdt = "fdt-0";
          ramdisk = "initrd";
        };
      };
    };
  '';
in
{
  system.build.fitImage =
    pkgs.runCommand "fit-image"
      {
        nativeBuildInputs = with pkgs.buildPackages; [
          ubootTools
          dtc
        ];
        # The initrd embeds the store, so skip the reference scan.
        __structuredAttrs = true;
        unsafeDiscardReferences.out = true;
      }
      ''
        mkdir $out
        mkimage -f ${its} $out/fitImage.itb
      '';
}
