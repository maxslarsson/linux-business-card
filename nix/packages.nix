inputs:
let
  bootInQemu =
    pkgs: name: mixosConfiguration:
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
          -drive if=sd,snapshot=on,format=raw,file=${mixosConfiguration.config.system.build.sdImage}/sd.img \
          "$@"
      '';
    };
in
inputs.nixpkgs.lib.mapAttrs (_: pkgs: {
  card-qemu = bootInQemu pkgs "card-qemu" inputs.self.mixosConfigurations.card;
  card-debug-qemu = bootInQemu pkgs "card-debug-qemu" inputs.self.mixosConfigurations.card-debug;
}) inputs.self.legacyPackages
