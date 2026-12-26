{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.system.build) fitImage;
  bootCommand = lib.concatStringsSep " " [
    # After a FEL boot, the FIT is already in RAM.
    "if test -n $fel_booted;"
    "then setenv bootargs earlycon;"
    "else sf probe && sf read ${fitImage.ramAddress} ${fitImage.flashOffset} @fitSize@;"
    "fi &&"
    # Naming each part prints less than using the FIT's configuration.
    "bootm ${fitImage.ramAddress}:kernel :initrd :fdt"
  ];
  options = import ./options.nix lib // {
    BOOTCOMMAND = lib.kernel.freeform ''"${bootCommand}"'';
  };
in
{
  system.build.uboot = pkgs.buildUBoot {
    defconfig = "LicheePi_Zero_defconfig";
    filesToInstall = [ "u-boot-sunxi-with-spl.bin" ];
    extraConfig = lib.concatMapAttrsStringSep "\n" (
      name: value: "CONFIG_${name}=${value.tristate or value.freeform}"
    ) options;
    # Fill in fitSize. U-Boot reads numbers as hex.
    postConfigure = ''
      bytes=$(stat -c %s ${fitImage}/fitImage.itb)
      fitSize=$(printf 0x%x $bytes)
      substituteInPlace .config --subst-var fitSize
    '';
    extraMeta.platforms = [ "armv7l-linux" ];
  };
}
