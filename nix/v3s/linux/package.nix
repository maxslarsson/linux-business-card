args@{
  buildLinux,
  lib,
  linuxManualConfig,
  linux_7_3,
  ...
}:
let
  # Only generates the .config. buildLinux can't build a kernel without modules.
  tinyLinux = buildLinux {
    inherit (linux_7_3) version src modDirVersion;
    kernelPatches = args.kernelPatches or [ ];

    defconfig = "tinyconfig";
    structuredExtraConfig = import ./options.nix lib;
    enableCommonConfig = false;
    # Fail if an option doesn't take effect.
    ignoreConfigErrors = false;
  };
in
(linuxManualConfig {
  inherit (tinyLinux)
    version
    src
    modDirVersion
    kernelPatches
    configfile
    ;
}).overrideAttrs
  (old: {
    postPatch = old.postPatch or "" + ''
      echo '#include "${../spi-flash.dtsi}"' >> arch/arm/boot/dts/allwinner/sun8i-v3s-licheepi-zero.dts
    '';
  })
