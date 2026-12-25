{ config, pkgs, ... }:
{
  system.build.uboot = pkgs.v3s.uboot.override { inherit (config.card) debug; };
}
