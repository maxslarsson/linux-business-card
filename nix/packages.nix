inputs:
inputs.nixpkgs.lib.mapAttrs (
  _: pkgs:
  let
    inherit (inputs.self.mixosConfigurations.card.config.system.build) fitImage uboot;

    # Compiles much faster.
    qemu = pkgs.qemu.override {
      minimal = true;
      hostCpuTargets = [ "arm-softmmu" ];
    };

    flashImage = pkgs.runCommand "flash.img" { } ''
      # Erased flash is all ones.
      head -c 8M /dev/zero | tr '\0' '\377' > $out
      dd if=${uboot}/u-boot-sunxi-with-spl.bin of=$out conv=notrunc
      dd if=${fitImage}/fitImage.itb of=$out seek=$((${fitImage.flashOffset}))B conv=notrunc
    '';
  in
  {
    card-qemu = pkgs.writeShellApplication {
      name = "card-qemu";
      runtimeInputs = [ qemu ];
      text = ''
        # Ctrl-A x quits.
        exec qemu-system-arm \
          -M licheepi-zero \
          -nographic \
          -drive snapshot=on,format=raw,if=mtd,file=${flashImage} \
          "$@"
      '';
    };

    # These need the card in FEL mode.
    card-write-ram = pkgs.writeShellApplication {
      name = "card-write-ram";
      runtimeInputs = [ pkgs.sunxi-tools ];
      text = ''
        sunxi-fel -p \
          uboot ${uboot}/u-boot-sunxi-with-spl.bin \
          write ${fitImage.ramAddress} ${fitImage}/fitImage.itb
      '';
    };
    card-write-spi-flash = pkgs.writeShellApplication {
      name = "card-write-spi-flash";
      runtimeInputs = [ pkgs.sunxi-tools ];
      text = ''
        sunxi-fel -p \
          spiflash-write 0 ${uboot}/u-boot-sunxi-with-spl.bin \
          spiflash-write ${fitImage.flashOffset} ${fitImage}/fitImage.itb
      '';
    };
  }
) inputs.self.legacyPackages
