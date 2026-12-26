{
  inputs,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./fit-image.nix
    ./sd-image.nix
    ./spi-flash-image.nix
    ./uboot
  ];

  options.card.debug = lib.mkEnableOption "the debug build, for bringing up a board";

  config = {
    nixpkgs.pkgs = import inputs.nixpkgs {
      localSystem = "aarch64-linux";
      crossSystem = {
        config = "armv7l-unknown-linux-musleabihf";
        gcc = {
          cpu = "cortex-a7";
          fpu = "neon-vfpv4";
        };
      };
      overlays = [
        inputs.mixos.overlays.default
        inputs.self.overlays.default
      ];
    };

    boot.kernelPackages = pkgs.linuxPackagesFor (pkgs.callPackage ./linux/package.nix { });
    boot.kernelPatches = [
      {
        name = "spi-flash";
        patch = ./linux/spi-flash.patch;
      }
    ];

    services.watchdog.run = pkgs.writeScript "watchdog-run" ''
      #!/bin/sh
      exec /bin/watchdog -F -T 16 -t 5 /dev/watchdog
    '';

    # These need sockets, which the kernel leaves out.
    services.mdev.enable = false;
    services.syslogd.enable = false;
    services.klogd.enable = false;

    init.shell = {
      tty = "console";
      action = "askfirst";
      # cttyhack gives the shell job control.
      process = "/bin/cttyhack /bin/sh";
    };
  };
}
