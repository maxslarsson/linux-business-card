_: prev: {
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
}
