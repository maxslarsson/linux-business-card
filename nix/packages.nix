inputs:
let
  inherit (inputs.self.mixosConfigurations.card.config.system.build) toplevel;
in
inputs.nixpkgs.lib.mapAttrs (_: pkgs: {
  # Boots the card's kernel and initrd through QEMU's bundled OpenSBI, in the D1s's 64M of RAM.
  card-qemu = pkgs.writeShellApplication {
    name = "card-qemu";
    text = ''
      # Serial console on stdio. Ctrl-A x quits.
      exec ${pkgs.qemu}/bin/qemu-system-riscv64 \
        -M virt \
        -m 64M \
        -nographic \
        -kernel ${toplevel}/kernel \
        -initrd ${toplevel}/initrd \
        "$@"
    '';
  };
}) inputs.self.legacyPackages
