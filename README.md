# linux-business-card

The Linux image for a business card built around the Allwinner V3s, an ARM chip with one Cortex-A7 core and 64 MB of DDR2 inside the package. The image is built with Nix and [MixOS](https://codeberg.org/jmbaur/mixos), a minimal Linux built with Nix. The layout follows [imx9-mixos-demo](https://github.com/maxslarsson/imx9-mixos-demo).

The card boots mainline U-Boot, then mainline Linux. Until the card's own board exists, both are built for the Lichee Pi Zero, the V3s board that U-Boot and Linux already support.

## Build the SD image

Builds run on aarch64-linux, or on a Mac with a Linux builder.

```sh
nix build .#mixosConfigurations.card.config.system.build.sdImage
```

`result/sd.img` holds U-Boot at 8 KiB and a FAT partition with `fitImage.itb`: the kernel, the device tree and the initrd. The initrd holds the whole system as one erofs image, so the system runs from RAM. Write it to a microSD card with `dd`.

This build boots as fast as it can. U-Boot boots at once and never reads the serial console. The kernel boots with `quiet`, so after U-Boot's messages the console shows only kernel errors before MixOS's shell.

For bringing up a board, build `card-debug` instead. It is the same system with `card.debug` on: U-Boot waits 2 s for a key that stops it at its prompt, and the kernel prints its whole log, from its first lines on, through `earlycon`.

```sh
nix build .#mixosConfigurations.card-debug.config.system.build.sdImage
```

## Boot in QEMU

```sh
nix run .#card-qemu
nix run .#card-debug-qemu
```

QEMU boots the same SD image, `card-debug-qemu` the `card-debug` one, from its SPL on. QEMU has no V3s, so `nix/qemu/licheepi-zero.c` adds a machine for the Lichee Pi Zero with what the boot uses: the CPU, 64 MB of RAM and its controller, the SD card, the serial port, and the timers and clocks. Everything else reads as 0. QEMU is built from source for this. The serial console stays in your terminal. Press Ctrl-A and then x to quit.

## Repository layout

- `nix/mixos-configurations/default.nix` builds the `card` system, and `card-debug` from it with `card.debug` on.
- `nix/mixos-configurations/card/` is the card's MixOS configuration. `default.nix` declares `card.debug`, `fit-image.nix` builds the FIT, and `sd-image.nix` builds U-Boot for `card.debug` and the SD image. `mixos-netlink-seq.patch` fixes MixOS's init on 32-bit ARM, where it panicked bringing up the loopback interface.
- `nix/pkgs/linux/` is the kernel. `options.nix` lists the card's options on top of `tinyconfig`: only what the V3s needs to boot MixOS to a shell on its serial console. The build fails if an option doesn't exist or doesn't take effect.
- `nix/pkgs/uboot/` is mainline U-Boot for the Lichee Pi Zero, with a boot command that loads the FIT from the SD card. `options.nix` turns off the features that boot doesn't use, such as UEFI, standard boot and USB.
- `nix/overlays.nix` adds the packages in `nix/pkgs/` as `pkgs.v3s`, and the Lichee Pi Zero machine to `pkgs.qemu`.
- `nix/packages.nix` defines `card-qemu` and `card-debug-qemu`.
