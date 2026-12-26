inputs:
let
  inherit (inputs.nixpkgs) lib;
  inherit (inputs.self.mixosConfigurations) card card-debug;

  sdCard = { config, ... }: "if=sd,file=${config.system.build.sdImage}/sd.img";
  spiFlash = { config, ... }: "if=mtd,file=${config.system.build.spiFlashImage}/flash.img";

  # What each one boots from.
  drives = {
    card-qemu = sdCard card;
    card-spi-flash-qemu = spiFlash card;
    card-debug-qemu = sdCard card-debug;
    card-debug-spi-flash-qemu = spiFlash card-debug;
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
in
lib.mapAttrs (_: pkgs: lib.mapAttrs (bootInQemu pkgs) drives) inputs.self.legacyPackages
