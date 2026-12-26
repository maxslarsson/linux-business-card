inputs:
let
  inherit (inputs.nixpkgs) lib;
  inherit (inputs.self.mixosConfigurations) card card-debug;

  sdCard = { config, ... }: "if=sd,file=${config.system.build.sdImage}/sd.img";
  spiFlash = { config, ... }: "if=mtd,file=${config.system.build.spiFlashImage}/flash.img";
  uboot = { config, ... }: "${config.system.build.uboot}/u-boot-sunxi-with-spl.bin";
  fit = { config, ... }: "${config.system.build.fitImage}/fitImage.itb";

  # What each one boots from.
  drives = {
    card-qemu = sdCard card;
    card-spi-flash-qemu = spiFlash card;
    card-debug-qemu = sdCard card-debug;
    card-debug-spi-flash-qemu = spiFlash card-debug;
  };

  writeRam = mixosConfiguration: ''
    sunxi-fel -p \
      uboot ${uboot mixosConfiguration} \
      write 0x41c00000 ${fit mixosConfiguration}
  '';
  writeSpiFlash = mixosConfiguration: ''
    sunxi-fel -p \
      spiflash-write 0 ${uboot mixosConfiguration} \
      spiflash-write 0x80000 ${fit mixosConfiguration}
  '';

  # These need the card in FEL mode.
  writes = {
    card-write-ram = writeRam card;
    card-write-spi-flash = writeSpiFlash card;
    card-debug-write-ram = writeRam card-debug;
    card-debug-write-spi-flash = writeSpiFlash card-debug;
  };

  bootInQemu =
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

  writeOverFel =
    pkgs: name: text:
    pkgs.writeShellApplication {
      inherit name text;
      runtimeInputs = [ pkgs.sunxi-tools ];
    };
in
lib.mapAttrs (
  _: pkgs: lib.mapAttrs (bootInQemu pkgs) drives // lib.mapAttrs (writeOverFel pkgs) writes
) inputs.self.legacyPackages
