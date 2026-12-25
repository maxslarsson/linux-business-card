/*
 * Lichee Pi Zero, an Allwinner V3s board.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 *
 * Models what the business card's boot uses. Everything else in the V3s reads as 0.
 * Addresses and interrupts are from Linux's sun8i-v3s.dtsi, and the DRAM controller's from U-Boot.
 */

#include "qemu/osdep.h"
#include "qapi/error.h"
#include "qemu/error-report.h"
#include "qemu/units.h"
#include "hw/arm/boot.h"
#include "hw/arm/machines-qom.h"
#include "hw/char/serial-mm.h"
#include "hw/core/boards.h"
#include "hw/core/loader.h"
#include "hw/core/qdev-properties.h"
#include "hw/core/sysbus.h"
#include "hw/cpu/a15mpcore.h"
#include "hw/misc/allwinner-h3-ccu.h"
#include "hw/misc/allwinner-h3-sysctrl.h"
#include "hw/misc/unimp.h"
#include "hw/rtc/allwinner-rtc.h"
#include "hw/sd/allwinner-sdhost.h"
#include "hw/sd/sd.h"
#include "hw/timer/allwinner-a10-pit.h"
#include "hw/watchdog/allwinner-wdt.h"
#include "system/address-spaces.h"
#include "system/block-backend.h"
#include "system/system.h"
#include "target/arm/cpu-qom.h"
#include "target/arm/cpu.h"

#define V3S_DRAM 0x40000000
#define V3S_GIC 0x01c80000
#define V3S_NUM_SPI 128

/* What the boot ROM loads from the SD card. The SPL and its stack fit in it. */
#define SPL_SIZE (32 * KiB)

/*
 * DRAM controller, with the V3s's 64 MiB of DDR2 behind it: one rank of 2^13 rows, 2^2 banks and 2^11 byte pages.
 *
 * U-Boot's SPL finds the size by setting up a geometry that is too large and looking for addresses that wrap
 * around to the start of DRAM. The mirrors are those addresses.
 */
enum { ROW_BITS = 13, BANK_BITS = 2, PAGE_BITS = 11 };

enum {
    CTL_PIR = 0x1000,
    CTL_PGSR0 = 0x1010,
    CTL_STATR = 0x1018,
    CTL_DTCR = 0x10c0,
    CTL_DX0GSR0 = 0x1348,
    CTL_DX1GSR0 = 0x13c8,
};

typedef struct {
    MemoryRegion io;
    MemoryRegion mirrors[3];
    uint32_t regs[0x2000 / 4];
} V3sDram;

static void v3s_dram_set_mirror(MemoryRegion *mirror, bool wraps, hwaddr offset)
{
    memory_region_set_enabled(mirror, wraps && offset < 64 * MiB);
    memory_region_set_address(mirror, V3S_DRAM + offset);
}

static uint64_t v3s_dram_read(void *opaque, hwaddr offset, unsigned size)
{
    V3sDram *s = opaque;

    return s->regs[offset / 4];
}

static void v3s_dram_write(void *opaque, hwaddr offset, uint64_t value,
                           unsigned size)
{
    V3sDram *s = opaque;

    s->regs[offset / 4] = value;

    if (offset == 0) { /* The geometry */
        int bank_bits = extract32(value, 2, 1) + 2;
        int page_bits = extract32(value, 8, 4) + 3;

        v3s_dram_set_mirror(&s->mirrors[0], true,
                            1ULL << (ROW_BITS + bank_bits + page_bits));
        v3s_dram_set_mirror(&s->mirrors[1], bank_bits > BANK_BITS,
                            1ULL << (BANK_BITS + page_bits));
        v3s_dram_set_mirror(&s->mirrors[2], page_bits > PAGE_BITS,
                            1ULL << PAGE_BITS);
    } else if (offset == CTL_PIR) { /* Initialize and train */
        /* Training the second rank fails, since there is none. */
        bool failed = extract32(s->regs[CTL_DTCR / 4], 25, 1);

        s->regs[CTL_PGSR0 / 4] = 1 | failed << 22;
        s->regs[CTL_STATR / 4] = 1;
        s->regs[CTL_DX0GSR0 / 4] = failed << 25;
        s->regs[CTL_DX1GSR0 / 4] = failed << 25;
    }
}

static const MemoryRegionOps v3s_dram_ops = {
    .read = v3s_dram_read,
    .write = v3s_dram_write,
    .endianness = DEVICE_LITTLE_ENDIAN,
    .valid.min_access_size = 4,
    .valid.max_access_size = 4,
};

static void v3s_dram_init(MemoryRegion *ram)
{
    MemoryRegion *mem = get_system_memory();
    V3sDram *s = g_new0(V3sDram, 1);
    uint64_t ram_size = memory_region_size(ram);

    memory_region_init_io(&s->io, NULL, &v3s_dram_ops, s, "v3s-dram", 0x2000);
    memory_region_add_subregion(mem, 0x01c62000, &s->io);
    memory_region_add_subregion(mem, V3S_DRAM, ram);
    /* Addresses past the end wrap around too. The SPL's stack relies on it. */
    for (hwaddr offset = ram_size; offset < 2 * GiB; offset += ram_size) {
        MemoryRegion *wrap = g_new(MemoryRegion, 1);

        memory_region_init_alias(wrap, NULL, "v3s-dram-wrap", ram, 0, ram_size);
        memory_region_add_subregion(mem, V3S_DRAM + offset, wrap);
    }
    for (int i = 0; i < ARRAY_SIZE(s->mirrors); i++) {
        memory_region_init_alias(&s->mirrors[i], NULL, "v3s-dram-mirror", ram,
                                 0, 512);
        memory_region_set_enabled(&s->mirrors[i], false);
        memory_region_add_subregion_overlap(mem, V3S_DRAM, &s->mirrors[i], 1);
    }
}

static void licheepi_zero_init(MachineState *machine)
{
    static struct arm_boot_info boot_info = { .loader_start = V3S_DRAM };
    MemoryRegion *mem = get_system_memory();
    MemoryRegion *sram = g_new(MemoryRegion, 1);
    DriveInfo *sd = drive_get(IF_SD, 0, 0);
    g_autofree uint8_t *spl = g_malloc0(SPL_SIZE);
    DeviceState *cpu, *gic, *dev;

    if (machine->ram_size != 64 * MiB) {
        error_report("The V3s has 64 MiB of RAM");
        exit(1);
    }

    /* The lowest priority, so only what nothing below models. */
    create_unimplemented_device("v3s", 0x01000000, 16 * MiB);

    cpu = DEVICE(object_new(machine->cpu_type));
    /* U-Boot asks the CPU where the interrupt controller is. */
    qdev_prop_set_uint64(cpu, "reset-cbar", V3S_GIC);
    qdev_realize_and_unref(cpu, NULL, &error_fatal);

    gic = qdev_new(TYPE_A15MPCORE_PRIV);
    qdev_prop_set_uint32(gic, "num-cpu", 1);
    qdev_prop_set_uint32(gic, "num-irq", V3S_NUM_SPI + 32);
    sysbus_realize_and_unref(SYS_BUS_DEVICE(gic), &error_fatal);
    sysbus_mmio_map(SYS_BUS_DEVICE(gic), 0, V3S_GIC);
    for (int i = ARM_CPU_IRQ; i <= ARM_CPU_VFIQ; i++) {
        sysbus_connect_irq(SYS_BUS_DEVICE(gic), i, qdev_get_gpio_in(cpu, i));
    }

    memory_region_init_ram(sram, NULL, "v3s-sram", SPL_SIZE, &error_fatal);
    memory_region_add_subregion(mem, 0, sram);
    v3s_dram_init(machine->ram);

    sysbus_create_simple(TYPE_AW_H3_SYSCTRL, 0x01c00000, NULL);
    sysbus_create_simple(TYPE_AW_H3_CCU, 0x01c20000, NULL);
    sysbus_create_simple(TYPE_AW_RTC_SUN6I, 0x01c20400, NULL);

    dev = qdev_new(TYPE_AW_A10_PIT);
    qdev_prop_set_uint32(dev, "clk0-freq", 32768);
    qdev_prop_set_uint32(dev, "clk1-freq", 24000000);
    sysbus_realize_and_unref(SYS_BUS_DEVICE(dev), &error_fatal);
    sysbus_mmio_map(SYS_BUS_DEVICE(dev), 0, 0x01c20c00);
    sysbus_connect_irq(SYS_BUS_DEVICE(dev), 0, qdev_get_gpio_in(gic, 18));
    sysbus_connect_irq(SYS_BUS_DEVICE(dev), 1, qdev_get_gpio_in(gic, 19));

    dev = qdev_new(TYPE_AW_WDT_SUN6I);
    sysbus_realize_and_unref(SYS_BUS_DEVICE(dev), &error_fatal);
    sysbus_mmio_map_overlap(SYS_BUS_DEVICE(dev), 0, 0x01c20ca0, 1);

    serial_mm_init(mem, 0x01c28000, 2, qdev_get_gpio_in(gic, 0), 115200,
                   serial_hd(0), DEVICE_LITTLE_ENDIAN);

    dev = qdev_new(TYPE_AW_SDHOST_SUN5I);
    object_property_set_link(OBJECT(dev), "dma-memory", OBJECT(mem),
                             &error_fatal);
    sysbus_realize_and_unref(SYS_BUS_DEVICE(dev), &error_fatal);
    sysbus_mmio_map(SYS_BUS_DEVICE(dev), 0, 0x01c0f000);
    sysbus_connect_irq(SYS_BUS_DEVICE(dev), 0, qdev_get_gpio_in(gic, 60));

    if (sd) {
        BlockBackend *blk = blk_by_legacy_dinfo(sd);
        DeviceState *card = qdev_new(TYPE_SD_CARD);

        qdev_prop_set_drive_err(card, "drive", blk, &error_fatal);
        qdev_realize_and_unref(card, qdev_get_child_bus(dev, "sd-bus"),
                               &error_fatal);

        /* The boot ROM loads the SPL from 8 KiB into the card and runs it. */
        if (blk_pread(blk, 8 * KiB, SPL_SIZE, spl, 0) < 0) {
            error_report("Could not read the SPL from the SD card");
            exit(1);
        }
        rom_add_blob_fixed("v3s-spl", spl, SPL_SIZE, 0);
    }

    boot_info.ram_size = machine->ram_size;
    arm_load_kernel(ARM_CPU(cpu), machine, &boot_info);
}

static void licheepi_zero_machine_init(MachineClass *mc)
{
    mc->desc = "Lichee Pi Zero (Allwinner V3s)";
    mc->init = licheepi_zero_init;
    mc->block_default_type = IF_SD;
    mc->default_cpu_type = ARM_CPU_TYPE_NAME("cortex-a7");
    mc->default_ram_size = 64 * MiB;
    mc->default_ram_id = "licheepi-zero.ram";
}

DEFINE_MACHINE_ARM("licheepi-zero", licheepi_zero_machine_init)
