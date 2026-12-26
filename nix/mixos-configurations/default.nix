inputs: {
  card = inputs.mixos.lib.mixosSystem {
    modules = [
      { _module.args.inputs = inputs; }
      ./card
    ];
  };
}
