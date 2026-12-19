_: {
  # Every nix/pkgs/<name>/package.nix becomes pkgs.card.<name>.
  default = final: _: {
    card = final.lib.recurseIntoAttrs (
      final.makeScopeWithSplicing' {
        otherSplices = final.generateSplicesForMkScope "card";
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
