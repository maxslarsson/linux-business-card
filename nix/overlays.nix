_: {
  default = final: prev: {
    # QEMU has no V3s machine.
    qemu = prev.qemu.overrideAttrs (old: {
      postPatch = old.postPatch or "" + ''
        cp ${../qemu/licheepi-zero.c} hw/arm/licheepi-zero.c
        cp ${../qemu/v3s-spi.c} hw/arm/v3s-spi.c
        substituteInPlace hw/arm/meson.build \
          --replace-fail "'orangepi.c'" "'orangepi.c', 'licheepi-zero.c', 'v3s-spi.c'"
      '';
    });

    # nix/v3s/<name>/package.nix becomes pkgs.v3s.<name>.
    v3s = final.lib.recurseIntoAttrs (
      final.makeScopeWithSplicing' {
        otherSplices = final.generateSplicesForMkScope "v3s";
        f =
          self:
          final.lib.packagesFromDirectoryRecursive {
            inherit (self) callPackage;
            directory = ./v3s;
          };
      }
    );
  };
}
