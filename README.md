# linux-business-card

A business card that runs Linux on an Allwinner V3s, built with Nix and [MixOS](https://codeberg.org/jmbaur/mixos). It's at a very early stage.

You need Nix and an aarch64-linux builder. On a Mac, that's a Linux builder VM.

Boot the card's image in QEMU (Ctrl-A, then X to quit):

```sh
nix run .#card-qemu
```

Put a card in FEL mode, the V3s's USB boot mode, and connect it over USB. Then boot it from RAM, or write the image to its SPI flash:

```sh
nix run .#card-write-ram
nix run .#card-write-spi-flash
```

## See the boot log

Booting from RAM always prints the kernel log. Booting from SPI flash doesn't, but `dmesg` shows it once you have a shell.

If the card doesn't get that far, stop U-Boot and turn the log on. Hold Ctrl-C on the serial console while the card starts, until you see U-Boot's `=>` prompt. Then run:

```
setenv bootargs earlycon
boot
```

This lasts for one boot.
