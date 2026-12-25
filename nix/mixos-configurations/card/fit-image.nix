{ config, pkgs, ... }:
let
  inherit (config.boot.kernelPackages) kernel;
  its = pkgs.writeText "fitImage.its" ''
    /dts-v1/;

    / {
      description = "Linux for the card";
      #address-cells = <1>;

      images {
        kernel {
          data = /incbin/("${kernel}/zImage");
          type = "kernel";
          arch = "arm";
          os = "linux";
          compression = "none";
          /* sunxi's kernel_addr_r with 64 MiB of DRAM. The zImage unpacks itself from here to the start of RAM. */
          load = <0x41000000>;
          entry = <0x41000000>;
          hash { algo = "crc32"; };
        };

        fdt {
          data = /incbin/("${kernel}/dtbs/sun8i-v3s-licheepi-zero.dtb");
          type = "flat_dt";
          arch = "arm";
          compression = "none";
          hash { algo = "crc32"; };
        };

        initrd {
          data = /incbin/("${config.system.build.initrd}/initrd");
          type = "ramdisk";
          arch = "arm";
          os = "linux";
          /* MixOS's xz cpio, which the kernel unpacks itself. */
          compression = "none";
          hash { algo = "crc32"; };
        };
      };

      configurations {
        default = "card";

        card {
          kernel = "kernel";
          fdt = "fdt";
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
        nativeBuildInputs = with pkgs; [
          dtc
          ubootTools
        ];
        allowedReferences = [ ];
      }
      ''
        mkdir $out
        mkimage -f ${its} $out/fitImage.itb
      '';
}
