{ inputs, pkgs, ... }:
{
  nixpkgs.pkgs = import inputs.nixpkgs {
    localSystem = "aarch64-linux";
    # The D1s's C906 is plain rv64gc to gcc, nixpkgs's riscv64 default.
    crossSystem.config = "riscv64-unknown-linux-musl";
    overlays = [
      inputs.mixos.overlays.default
      inputs.self.overlays.default
    ];
  };

  boot.kernelPackages = pkgs.linuxPackagesFor pkgs.card.linux;

  init.shell = {
    tty = "console";
    action = "askfirst";
    # Reopens /dev/console's real tty so the shell gets job control.
    process = "/bin/cttyhack /bin/sh";
  };
}
