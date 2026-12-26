inputs:
inputs.nixpkgs.lib.mapAttrs (
  _: pkgs:
  let
    card = inputs.self.mixosConfigurations.card.config.system.build;
    card-debug = inputs.self.mixosConfigurations.card-debug.config.system.build;

    # Compiles much faster.
    qemu = pkgs.qemu.override {
      minimal = true;
      hostCpuTargets = [ "arm-softmmu" ];
    };

    bootInQemu =
      name: drive:
      pkgs.writeShellApplication {
        inherit name;
        runtimeInputs = [ qemu ];
        text = ''
          # Ctrl-A x quits.
          exec qemu-system-arm \
            -M licheepi-zero \
            -nographic \
            -drive snapshot=on,format=raw,${drive} \
            "$@"
        '';
      };

    bootFromSdCard = name: build: bootInQemu name "if=sd,file=${build.sdImage}/sd.img";

    bootFromSpiFlash =
      name: build:
      let
        flashImage = pkgs.runCommand "flash.img" { } ''
          # Erased flash is all ones.
          head -c 8M /dev/zero | tr '\0' '\377' > $out
          dd if=${build.uboot}/u-boot-sunxi-with-spl.bin of=$out conv=notrunc
          dd if=${build.fitImage}/fitImage.itb of=$out bs=512K seek=1 conv=notrunc
        '';
      in
      bootInQemu name "if=mtd,file=${flashImage}";

    writeRam =
      name: build:
      pkgs.writeShellApplication {
        inherit name;
        runtimeInputs = [ pkgs.sunxi-tools ];
        text = ''
          sunxi-fel -p \
            uboot ${build.uboot}/u-boot-sunxi-with-spl.bin \
            write 0x41c00000 ${build.fitImage}/fitImage.itb
        '';
      };

    writeSpiFlash =
      name: build:
      pkgs.writeShellApplication {
        inherit name;
        runtimeInputs = [ pkgs.sunxi-tools ];
        text = ''
          sunxi-fel -p \
            spiflash-write 0 ${build.uboot}/u-boot-sunxi-with-spl.bin \
            spiflash-write 0x80000 ${build.fitImage}/fitImage.itb
        '';
      };
  in
  {
    card-qemu = bootFromSdCard "card-qemu" card;
    card-spi-flash-qemu = bootFromSpiFlash "card-spi-flash-qemu" card;
    card-debug-qemu = bootFromSdCard "card-debug-qemu" card-debug;
    card-debug-spi-flash-qemu = bootFromSpiFlash "card-debug-spi-flash-qemu" card-debug;

    # These need the card in FEL mode.
    card-write-ram = writeRam "card-write-ram" card;
    card-write-spi-flash = writeSpiFlash "card-write-spi-flash" card;
    card-debug-write-ram = writeRam "card-debug-write-ram" card-debug;
    card-debug-write-spi-flash = writeSpiFlash "card-debug-write-spi-flash" card-debug;
  }
) inputs.self.legacyPackages
