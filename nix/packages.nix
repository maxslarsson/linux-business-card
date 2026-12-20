inputs:
let
  inherit (inputs.nixpkgs) lib;

  # Where the V3s's U-Boot loads the FIT too, inside the 64 MiB of RAM QEMU gets.
  fitAddr = "0x41c00000";

  # QEMU can't run the V3s's U-Boot, so this U-Boot boots a card SD image, with QEMU's device tree in place of the V3s's.
  # It turns off the features the card's U-Boot turns off, so the image boots here without them too, and follows card.debug as the card's does.
  ubootFor =
    { nixpkgs, system, ... }:
    let
      inherit (system.build) uboot;
    in
    nixpkgs.pkgs.buildUBoot {
      defconfig = "qemu_arm_defconfig";
      filesToInstall = [ "u-boot.bin" ];
      extraConfig =
        uboot.trimConfig
        + uboot.debugConfig
        + ''
          # The V3s U-Boot's malloc size. qemu_arm's 16 MiB, under its 16 MiB stack reservation, would leave no room for the FIT at fitAddr.
          CONFIG_SYS_MALLOC_LEN=0x220000
          # qemu_arm's unit tests need GPT, and its preboot runs `usb start`. The card's U-Boot has neither.
          # CONFIG_UNIT_TEST is not set
          CONFIG_PREBOOT=""
          CONFIG_BOOTCOMMAND="load virtio 0:1 ${fitAddr} fitImage.itb && bootm ${fitAddr} ${fitAddr} ''${fdtcontroladdr}"
        '';
      preConfigure = lib.optionalString (!uboot.debug) ''
        printf '\nsilent=1\n' >> board/emulation/qemu-arm/qemu-arm.env
      '';
      extraMeta.platforms = [ "armv7l-linux" ];
    };

  # Boots a card SD image on QEMU's virt machine, with a Cortex-A7 and the V3s's 64M of RAM.
  qemuFor =
    pkgs: name: config:
    pkgs.writeShellApplication {
      inherit name;
      text = ''
        # Serial console on stdio. Ctrl-A x quits.
        exec ${pkgs.qemu}/bin/qemu-system-arm \
          -M virt \
          -cpu cortex-a7 \
          -m 64M \
          -nographic \
          -bios ${ubootFor config}/u-boot.bin \
          -drive if=none,id=sd,format=raw,readonly=on,file=${config.system.build.sdImage}/sd.img \
          -device virtio-blk-device,drive=sd \
          "$@"
      '';
    };
in
lib.mapAttrs (_: pkgs: {
  card-qemu = qemuFor pkgs "card-qemu" inputs.self.mixosConfigurations.card.config;
  card-debug-qemu = qemuFor pkgs "card-debug-qemu" inputs.self.mixosConfigurations.card-debug.config;
}) inputs.self.legacyPackages
