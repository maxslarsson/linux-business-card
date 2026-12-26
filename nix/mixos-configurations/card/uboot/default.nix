{
  config,
  lib,
  pkgs,
  ...
}:
let
  options = import ./options.nix {
    inherit lib;
    inherit (config.card) debug;
  };
in
{
  system.build.uboot = pkgs.buildUBoot {
    defconfig = "LicheePi_Zero_defconfig";
    filesToInstall = [ "u-boot-sunxi-with-spl.bin" ];
    extraConfig = lib.concatMapAttrsStringSep "\n" (
      name: value: "CONFIG_${name}=${value.tristate or value.freeform}"
    ) options;
    extraMeta.platforms = [ "armv7l-linux" ];
  };
}
