{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Only generates the .config. buildLinux can't build a kernel without modules.
  tinyLinux = pkgs.buildLinux {
    inherit (pkgs.linux_7_3) version src modDirVersion;
    inherit (config.boot) kernelPatches;

    defconfig = "tinyconfig";
    structuredExtraConfig = import ./options.nix lib;
    enableCommonConfig = false;
    # Fail if an option doesn't take effect.
    ignoreConfigErrors = false;
  };
in
{
  boot.kernelPackages = pkgs.linuxPackagesFor (
    pkgs.linuxManualConfig {
      inherit (tinyLinux)
        version
        src
        modDirVersion
        configfile
        ;
    }
  );
  boot.kernelPatches = [
    {
      name = "spi-flash";
      patch = ./spi-flash.patch;
    }
  ];
}
