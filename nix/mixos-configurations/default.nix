inputs:
let
  card = inputs.mixos.lib.mixosSystem {
    modules = [
      {
        nixpkgs.pkgs = import inputs.nixpkgs {
          localSystem = "aarch64-linux";
          crossSystem = {
            config = "armv7l-unknown-linux-musleabihf";
            # The V3s's one Cortex-A7, with NEON and VFPv4.
            gcc = {
              cpu = "cortex-a7";
              fpu = "neon-vfpv4";
            };
          };
          overlays = [
            inputs.mixos.overlays.default
            inputs.self.overlays.default
          ];
        };
      }
      ./card
    ];
  };
in
{
  inherit card;
  # The card with card.debug on. It extends the card's system, so the two differ only in what card.debug changes.
  card-debug = card.extendModules { modules = [ { card.debug = true; } ]; };
}
