{
  description = "A Linux business card: KiCad hardware and a MixOS image for the Allwinner D1s";

  inputs = {
    mixos.url = "git+https://codeberg.org/jmbaur/mixos?shallow=1";
    nixpkgs.follows = "mixos/nixpkgs";
  };

  outputs = inputs: {
    formatter = import ./nix/formatter.nix inputs;
    legacyPackages = import ./nix/legacy-packages.nix inputs;
    overlays = import ./nix/overlays.nix inputs;
    packages = import ./nix/packages.nix inputs;
    mixosConfigurations = import ./nix/mixos-configurations inputs;
  };
}
