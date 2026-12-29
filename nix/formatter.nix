inputs:
let
  inherit (inputs.nixpkgs) lib;
in
lib.mapAttrs (
  _: pkgs:
  pkgs.treefmt.withConfig {
    settings = {
      formatter = {
        nixfmt = {
          command = lib.getExe pkgs.nixfmt;
          includes = [ "*.nix" ];
        };
        clang-format = {
          # Smaller than clang-tools.
          command = lib.getExe' pkgs.llvmPackages.clang-unwrapped "clang-format";
          options = [ "-i" ];
          includes = [ "*.c" ];
        };
      };
    };
  }
) inputs.self.legacyPackages
