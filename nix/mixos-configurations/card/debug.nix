{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.card.debug = lib.mkEnableOption "the debug build, for bringing up a board";

  config.system.build.uboot = pkgs.v3s.uboot.override { inherit (config.card) debug; };
}
