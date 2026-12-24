args@{
  buildLinux,
  lib,
  linuxManualConfig,
  linux_7_3,
  ...
}:
let
  # This kernel is only used for the .config it generates. buildLinux always installs modules, so it can't build a kernel without them.
  tinyLinux = buildLinux {
    inherit (linux_7_3) version src modDirVersion;
    kernelPatches = args.kernelPatches or [ ];

    defconfig = "tinyconfig";
    structuredExtraConfig = import ./options.nix lib.kernel;
    # Leave out the options nixpkgs sets for every kernel.
    enableCommonConfig = false;
    # Fail when an option doesn't exist or doesn't take effect. buildLinux only warns on 32-bit ARM.
    ignoreConfigErrors = false;
  };
in
linuxManualConfig {
  inherit (tinyLinux)
    version
    src
    modDirVersion
    kernelPatches
    configfile
    ;
}
