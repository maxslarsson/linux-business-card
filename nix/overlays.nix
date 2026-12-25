_: {
  default = final: prev: {
    # QEMU has no V3s, so this adds a machine for the Lichee Pi Zero.
    qemu = prev.qemu.overrideAttrs (old: {
      postPatch = old.postPatch or "" + ''
        cp ${../qemu/licheepi-zero.c} hw/arm/licheepi-zero.c
        substituteInPlace hw/arm/meson.build \
          --replace-fail "'orangepi.c'" "'orangepi.c', 'licheepi-zero.c'"
      '';
    });

    # Every nix/pkgs/<name>/package.nix becomes pkgs.v3s.<name>.
    v3s = final.lib.recurseIntoAttrs (
      final.makeScopeWithSplicing' {
        otherSplices = final.generateSplicesForMkScope "v3s";
        f =
          self:
          final.lib.packagesFromDirectoryRecursive {
            inherit (self) callPackage;
            directory = ./pkgs;
          };
      }
    );
  };
}
