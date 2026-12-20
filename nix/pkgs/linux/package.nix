args@{
  linuxManualConfig,
  linux_7_3,
  ...
}:
linuxManualConfig {
  inherit (linux_7_3) version src modDirVersion;
  configfile = ./.config;
  kernelPatches = args.kernelPatches or [ ];
}
