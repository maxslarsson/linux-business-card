inputs:
let
  inherit (inputs.nixpkgs) lib;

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
          -bios ${config.system.build.uboot.override { machine = "virt"; }}/u-boot.bin \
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
