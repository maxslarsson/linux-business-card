{
  config,
  lib,
  pkgs,
  ...
}:
let
  options = import ./options.nix lib;
in
{
  system.build.uboot = pkgs.buildUBoot {
    defconfig = "LicheePi_Zero_defconfig";
    filesToInstall = [ "u-boot-sunxi-with-spl.bin" ];
    extraConfig = lib.concatMapAttrsStringSep "\n" (
      name: value: "CONFIG_${name}=${value.tristate or value.freeform}"
    ) options;
    # U-Boot reads numbers as hex.
    postConfigure = ''
      bytes=$(stat -c %s ${config.system.build.fitImage}/fitImage.itb)
      fitSize=$(printf 0x%x $bytes)
      substituteInPlace .config --subst-var fitSize
    '';
    extraMeta.platforms = [ "armv7l-linux" ];
  };
}
