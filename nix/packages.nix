inputs:
let
  inherit (inputs.nixpkgs) lib;
  inherit (inputs.self.mixosConfigurations) card card-debug;

  sdCardDrive = { config, ... }: "if=sd,file=${config.system.build.sdImage}/sd.img";
  ubootFile = { config, ... }: "${config.system.build.uboot}/u-boot-sunxi-with-spl.bin";
  fitImageFile = { config, ... }: "${config.system.build.fitImage}/fitImage.itb";

  spiFlashDrive =
    pkgs: mixosConfiguration:
    let
      flashImage = pkgs.runCommand "flash.img" { } ''
        # Erased flash is all ones.
        head -c 8M /dev/zero | tr '\0' '\377' > $out
        dd if=${ubootFile mixosConfiguration} of=$out conv=notrunc
        dd if=${fitImageFile mixosConfiguration} of=$out bs=512K seek=1 conv=notrunc
      '';
    in
    "if=mtd,file=${flashImage}";

  # What each one boots from.
  qemuDrives = pkgs: {
    card-qemu = sdCardDrive card;
    card-spi-flash-qemu = spiFlashDrive pkgs card;
    card-debug-qemu = sdCardDrive card-debug;
    card-debug-spi-flash-qemu = spiFlashDrive pkgs card-debug;
  };

  writeRamScript = mixosConfiguration: ''
    sunxi-fel -p \
      uboot ${ubootFile mixosConfiguration} \
      write 0x41c00000 ${fitImageFile mixosConfiguration}
  '';
  writeSpiFlashScript = mixosConfiguration: ''
    sunxi-fel -p \
      spiflash-write 0 ${ubootFile mixosConfiguration} \
      spiflash-write 0x80000 ${fitImageFile mixosConfiguration}
  '';

  # These need the card in FEL mode.
  felScripts = {
    card-write-ram = writeRamScript card;
    card-write-spi-flash = writeSpiFlashScript card;
    card-debug-write-ram = writeRamScript card-debug;
    card-debug-write-spi-flash = writeSpiFlashScript card-debug;
  };

  mkQemuPackage =
    pkgs: name: drive:
    let
      # Compiles much faster.
      qemu = pkgs.qemu.override {
        minimal = true;
        hostCpuTargets = [ "arm-softmmu" ];
      };
    in
    pkgs.writeShellApplication {
      inherit name;
      text = ''
        # Ctrl-A x quits.
        exec ${qemu}/bin/qemu-system-arm \
          -M licheepi-zero \
          -nographic \
          -drive snapshot=on,format=raw,${drive} \
          "$@"
      '';
    };

  mkFelPackage =
    pkgs: name: text:
    pkgs.writeShellApplication {
      inherit name text;
      runtimeInputs = [ pkgs.sunxi-tools ];
    };
in
lib.mapAttrs (
  _: pkgs:
  lib.mapAttrs (mkQemuPackage pkgs) (qemuDrives pkgs) // lib.mapAttrs (mkFelPackage pkgs) felScripts
) inputs.self.legacyPackages
