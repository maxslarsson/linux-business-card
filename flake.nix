{
  description = "A MixOS image for a Linux business card built on the Allwinner V3s";

  inputs = {
    mixos.url = "git+https://codeberg.org/maxslarsson/mixos?ref=netlink-seq-time32&shallow=1";
    nixpkgs.follows = "mixos/nixpkgs";
  };

  outputs = inputs: {
    formatter = import ./nix/formatter.nix inputs;
    legacyPackages = import ./nix/legacy-packages.nix inputs;
    overlays = import ./nix/overlays.nix inputs;
    packages = import ./nix/packages.nix inputs;
    mixosConfigurations = import ./nix/mixos-configurations.nix inputs;
  };
}
