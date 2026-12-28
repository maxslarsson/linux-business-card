_: {
  default = _: prev: {
    # QEMU has no V3s machine.
    qemu = prev.qemu.overrideAttrs (old: {
      postPatch = old.postPatch or "" + ''
        cp ${../qemu/licheepi-zero.c} hw/arm/licheepi-zero.c
        cp ${../qemu/v3s-spi.c} hw/arm/v3s-spi.c
        substituteInPlace hw/arm/meson.build \
          --replace-fail "'orangepi.c'" "'orangepi.c', 'licheepi-zero.c', 'v3s-spi.c'"
      '';
    });
  };
}
