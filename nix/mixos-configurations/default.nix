inputs:
let
  inherit (inputs.nixpkgs.lib) mapAttrs mkDefault filterAttrs;
in
# One MixOS system per folder.
mapAttrs (
  name: _:
  inputs.mixos.lib.mixosSystem {
    modules = [
      (
        { pkgs, ... }:
        {
          _module.args.inputs = inputs;
          etc."hostname".source = mkDefault (pkgs.writeText "hostname" name);
        }
      )
      ./${name}/default.nix
    ];
  }
) (filterAttrs (_: type: type == "directory") (builtins.readDir ./.))
// {
  # The card with card.debug on. It extends the card's system, hostname included, so the two differ only in what card.debug changes.
  card-debug = inputs.self.mixosConfigurations.card.extendModules {
    modules = [ { card.debug = true; } ];
  };
}
