_: {
  # QEMU has no V3s machine.
  qemu = _: prev: {
    qemu = prev.qemu.overrideAttrs (old: {
      postPatch = old.postPatch or "" + ''
        cp ${../qemu/licheepi-zero.c} hw/arm/licheepi-zero.c
        cp ${../qemu/v3s-spi.c} hw/arm/v3s-spi.c
        substituteInPlace hw/arm/meson.build \
          --replace-fail "'orangepi.c'" "'orangepi.c', 'licheepi-zero.c', 'v3s-spi.c'"
      '';
    });
  };

  card = _: prev: {
    # Smaller than a dynamic BusyBox plus all of musl.
    busybox = prev.busybox.override { enableStatic = true; };
  };
}
