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
  # The card with card.debug on. It extends the card's system, so the two differ only in what card.debug changes.
  card-debug = card.extendModules { modules = [ { card.debug = true; } ]; };
}
