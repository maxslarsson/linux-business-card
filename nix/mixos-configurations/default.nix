inputs:
let
  card = inputs.mixos.lib.mixosSystem {
    modules = [
      { _module.args.inputs = inputs; }
      ./card
    ];
  };
in
{
  inherit card;
  card-debug = card.extendModules { modules = [ { card.debug = true; } ]; };
}
