{ inputs, ... }:
{
  imports = [
    ./fit-image.nix
    ./linux
    ./uboot
  ];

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
      (import ./busybox.nix)
    ];
  };

  # The longest the V3s's watchdog can wait.
  boot.watchdog.timeout = 16;

  # These need sockets, which the kernel leaves out.
  services.mdev.enable = false;
  services.syslogd.enable = false;

  # The card has no cron jobs.
  services.crond.enable = false;

  init.shell = {
    tty = "console";
    action = "askfirst";
    # cttyhack gives the shell job control.
    process = "/bin/cttyhack /bin/sh";
  };
}
