_: {
  # Every nix/pkgs/<name>/package.nix becomes pkgs.v3s.<name>.
  default = final: _: {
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
