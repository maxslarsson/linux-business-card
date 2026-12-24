inputs:
let
  inherit (inputs.nixpkgs) lib;

  # Boots a card SD image in QEMU from its SPL on, as the V3s's boot ROM does.
  bootInQemu =
    pkgs: name: mixosConfiguration:
    let
      # Only what the card needs, which compiles much faster.
      qemu = pkgs.qemu.override {
        minimal = true;
        hostCpuTargets = [ "arm-softmmu" ];
      };
    in
    pkgs.writeShellApplication {
      inherit name;
      text = ''
        # Serial console on stdio. Ctrl-A x quits.
        exec ${qemu}/bin/qemu-system-arm \
          -M licheepi-zero \
          -nographic \
          -drive if=sd,snapshot=on,format=raw,file=${mixosConfiguration.config.system.build.sdImage}/sd.img \
          "$@"
      '';
    };
in
lib.mapAttrs (_: pkgs: {
  card-qemu = bootInQemu pkgs "card-qemu" inputs.self.mixosConfigurations.card;
  card-debug-qemu = bootInQemu pkgs "card-debug-qemu" inputs.self.mixosConfigurations.card-debug;
}) inputs.self.legacyPackages
