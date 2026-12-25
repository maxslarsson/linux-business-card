inputs:
let
  inherit (inputs.nixpkgs) lib;
  inherit (inputs.self.mixosConfigurations) card card-debug;

  uboot = { config, ... }: "${config.system.build.uboot}/u-boot-sunxi-with-spl.bin";
  fit = { config, ... }: "${config.system.build.fitImage}/fitImage.itb";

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
  scripts = {
    card-write-ram = writeRam card;
    card-write-spi-flash = writeSpiFlash card;
    card-debug-write-ram = writeRam card-debug;
    card-debug-write-spi-flash = writeSpiFlash card-debug;
  };

  mkApp = pkgs: name: text: {
    type = "app";
    program = lib.getExe (
      pkgs.writeShellApplication {
        inherit name text;
        runtimeInputs = [ pkgs.sunxi-tools ];
      }
    );
  };
in
lib.mapAttrs (_: pkgs: lib.mapAttrs (mkApp pkgs) scripts) inputs.self.legacyPackages
