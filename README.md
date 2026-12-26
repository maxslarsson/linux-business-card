# linux-business-card

A business card that runs Linux on an Allwinner V3s, built with Nix and [MixOS](https://codeberg.org/jmbaur/mixos). It's at a very early stage.

You need Nix and an aarch64-linux builder. On a Mac, that's a Linux builder VM.

Build the SD card image, `result/sd.img`:

```sh
nix build .#mixosConfigurations.card.config.system.build.sdImage
```

Boot it in QEMU from the SD card or SPI flash (Ctrl-A, then X to quit):

```sh
nix run .#card-qemu
nix run .#card-spi-flash-qemu
```

Put a card in FEL mode, the V3s's USB boot mode, and connect it over USB. Then boot it from RAM, or write the image to its SPI flash:

```sh
nix run .#card-write-ram
nix run .#card-write-spi-flash
```

For the debug build, replace `card` with `card-debug` in any of these. It prints the kernel log and gives you 2 seconds to stop U-Boot.
