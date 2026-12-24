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
  ];

  options.card.debug = lib.mkEnableOption "the debug build, for bringing up a board";

  config = {
    nixpkgs.pkgs = import inputs.nixpkgs {
      localSystem = "aarch64-linux";
      crossSystem = {
        config = "armv7l-unknown-linux-musleabihf";
        # The V3s's one Cortex-A7, with NEON and VFPv4.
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

    boot.kernelPackages = pkgs.linuxPackagesFor pkgs.v3s.linux;
    # On 32-bit ARM, musl sleeps with the 32-bit nanosleep syscall, which exists only with this. Without it every sleep returns at once, so init, runsvdir and crond spin. MixOS doesn't check for it.
    boot.requiredKernelConfig.COMPAT_32BIT_TIME = lib.kernel.yes;

    # MixOS's netlink code numbers its requests with C's time(). On 32-bit targets Zig's C import binds that to musl's legacy 32-bit time symbol but reads a 64-bit result, so init panics bringing up lo.
    # The kernel's lack of networking doesn't avoid that, because MixOS numbers the request before it opens the socket.
    mixos.package = pkgs.mixos.overrideAttrs (old: {
      patches = old.patches or [ ] ++ [ ./mixos-netlink-seq.patch ];
    });

    # The kernel leaves out the V3s's watchdog, which tops out at 16 s, under MixOS's 90 s boot timeout and its watchdog service's 30 s pings.
    # Left on with no device, MixOS only warns at boot and its service polls for /dev/watchdog forever.
    boot.watchdog.enable = false;

    # The kernel has no networking, so mdev and syslogd can't open their sockets and runsv would restart them every second.
    # klogd only waits for syslogd's socket.
    services.mdev.enable = false;
    services.syslogd.enable = false;
    services.klogd.enable = false;

    init.shell = {
      tty = "console";
      action = "askfirst";
      # Reopens /dev/console's real tty so the shell gets job control.
      process = "/bin/cttyhack /bin/sh";
    };
  };
}
