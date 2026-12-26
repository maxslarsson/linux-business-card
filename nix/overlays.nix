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
    busybox = prev.busybox.override {
      # Smaller than a dynamic BusyBox plus all of musl.
      enableStatic = true;
      # The biggest tools the card doesn't need.
      extraConfig = prev.lib.concatMapStrings (name: "CONFIG_${name} n\n") [
        # The kernel has no disks or I2C.
        "BLKID"
        "FDISK"
        "FEATURE_MOUNT_LABEL"
        "FINDFS"
        "FSCK"
        "FSCK_MINIX"
        "HDPARM"
        "I2CDETECT"
        "I2CDUMP"
        "I2CGET"
        "I2CSET"
        "I2CTRANSFER"

        # A second shell. The card uses ash.
        "HUSH"

        # Other big tools.
        "BC"
        "BZIP2"
        "CROND"
        "DC"
        "DPKG"
        "DPKG_DEB"
        "MPSTAT"
        "NMETER"
        "SVLOGD"
      ];
    };
  };
}
