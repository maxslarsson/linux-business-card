# linux-business-card

A business card that runs Linux on an Allwinner V3s, built with Nix and [MixOS](https://codeberg.org/jmbaur/mixos). It's at a very early stage.

Build the SD card image:

```sh
nix build .#mixosConfigurations.card.config.system.build.sdImage
```

Boot it in QEMU (Ctrl-A, then X to quit):

```sh
nix run .#card-qemu
```
