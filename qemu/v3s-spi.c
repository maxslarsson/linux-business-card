/*
 * The Allwinner V3s's SPI0 controller, and the part of the DMA controller that
 * it uses.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 *
 * Registers are from Linux's spi-sun6i.c and sun6i-dma.c.
 */

#include "qemu/osdep.h"
#include "hw/core/irq.h"
#include "hw/core/sysbus.h"
#include "hw/ssi/ssi.h"
#include "qemu/bswap.h"
#include "qemu/error-report.h"
#include "qemu/fifo8.h"
#include "qemu/module.h"
#include "system/address-spaces.h"

#define TYPE_V3S_SPI "v3s-spi"
OBJECT_DECLARE_SIMPLE_TYPE(V3sSpiState, V3S_SPI)

#define FIFO_SIZE 64

enum {
    SPI_GBL_CTL = 0x04,
    SPI_TFR_CTL = 0x08,
    SPI_INT_CTL = 0x10,
    SPI_INT_STA = 0x14,
    SPI_FIFO_CTL = 0x18,
    SPI_FIFO_STA = 0x1c,
    SPI_BURST_CNT = 0x30, /* Bytes in a transfer */
    SPI_XMIT_CNT = 0x34, /* How many of them come from the TX FIFO */
    SPI_TXDATA = 0x200,
    SPI_RXDATA = 0x300,
};

#define GBL_CTL_ENABLE BIT(0)
#define GBL_CTL_RST BIT(31)

#define TFR_CTL_CS_MASK 0x30
#define TFR_CTL_CS_MANUAL BIT(6)
#define TFR_CTL_CS_LEVEL BIT(7)
#define TFR_CTL_DHB BIT(8) /* Only receive once XMIT_CNT bytes are sent */
#define TFR_CTL_XCH BIT(31) /* A transfer is running */

/* The only interrupt Linux needs, since DMA does all long transfers. */
#define INT_TC BIT(12)

#define FIFO_CTL_RF_DRQ_EN BIT(8)
#define FIFO_CTL_RF_RST BIT(15)
#define FIFO_CTL_TF_DRQ_EN BIT(24)
#define FIFO_CTL_TF_RST BIT(31)

enum {
    DMA_IRQ_EN = 0x00,
    DMA_IRQ_STAT = 0x10,
    DMA_CHANNELS = 0x100,

    /* In each channel */
    DMA_CHAN_SIZE = 0x40,
    DMA_CHAN_ENABLE = 0x00,
    DMA_CHAN_LLI = 0x08,
};

/* There are 4 interrupt bits for each channel. */
#define DMA_IRQ_QUEUE(channel) (BIT(2) << (4 * (channel)))

/*
 * A descriptor's source (low half) and destination. Port 1 is RAM and port 23
 * is SPI0, with 0x20 added because its address is fixed.
 */
#define DMA_CFG_PORTS_MASK 0x003f003f
#define DMA_CFG_SPI0_TO_RAM 0x00010037
#define DMA_CFG_RAM_TO_SPI0 0x00370001

#define DMA_LLI_LAST 0xfffff800
#define DMA_NUM_CHANNELS 8

typedef struct {
    bool enabled;
    bool to_ram;
    uint32_t addr; /* In RAM */
    uint32_t len;
    uint32_t next; /* Descriptor */
} V3sDmaChannel;

struct V3sSpiState {
    SysBusDevice parent_obj;

    MemoryRegion spi_io;
    MemoryRegion dma_io;
    SSIBus *bus;
    qemu_irq spi_irq;
    qemu_irq dma_irq;
    qemu_irq cs;

    uint32_t regs[0x40 / 4];
    Fifo8 tx_fifo;
    Fifo8 rx_fifo;
    uint32_t transferred; /* Bytes of the current transfer */

    uint32_t dma_irq_en;
    uint32_t dma_irq_stat;
    V3sDmaChannel dma[DMA_NUM_CHANNELS];
};

static void v3s_spi_update_cs(V3sSpiState *s)
{
    uint32_t ctl = s->regs[SPI_TFR_CTL / 4];
    bool high = ctl & TFR_CTL_CS_MANUAL ? ctl & TFR_CTL_CS_LEVEL
                                        : !(ctl & TFR_CTL_XCH);

    /* Only chip select 0 is connected. */
    qemu_set_irq(s->cs, high || (ctl & TFR_CTL_CS_MASK));
}

/* Loads the channel's next descriptor, or stops after the last one. */
static void v3s_dma_load(V3sSpiState *s, int channel)
{
    V3sDmaChannel *ch = &s->dma[channel];
    AddressSpace *as = &address_space_memory;
    hwaddr desc = ch->next;
    uint32_t ports;

    if (desc == DMA_LLI_LAST) {
        ch->enabled = false;
        s->dma_irq_stat |= DMA_IRQ_QUEUE(channel);
        return;
    }

    ports = ldl_le_phys(as, desc) & DMA_CFG_PORTS_MASK;
    ch->to_ram = ports == DMA_CFG_SPI0_TO_RAM;
    ch->addr = ldl_le_phys(as, desc + (ch->to_ram ? 8 : 4));
    ch->len = ldl_le_phys(as, desc + 12);
    ch->next = ldl_le_phys(as, desc + 20);

    if (!ch->to_ram && ports != DMA_CFG_RAM_TO_SPI0) {
        error_report("v3s-spi: DMA channel %d isn't for SPI0", channel);
        ch->enabled = false;
    }
}

/* Moves one byte between RAM and a FIFO. Returns false if it can't. */
static bool v3s_dma_step(V3sSpiState *s)
{
    AddressSpace *as = &address_space_memory;
    uint32_t fifo_ctl = s->regs[SPI_FIFO_CTL / 4];
    bool can_read = (fifo_ctl & FIFO_CTL_RF_DRQ_EN) &&
                    !fifo8_is_empty(&s->rx_fifo);
    bool can_write = (fifo_ctl & FIFO_CTL_TF_DRQ_EN) &&
                     !fifo8_is_full(&s->tx_fifo);

    for (int i = 0; i < DMA_NUM_CHANNELS; i++) {
        V3sDmaChannel *ch = &s->dma[i];

        if (!ch->enabled) {
            continue;
        }
        if (ch->len == 0) {
            v3s_dma_load(s, i);
            return true;
        }
        if (ch->to_ram && can_read) {
            stb_phys(as, ch->addr++, fifo8_pop(&s->rx_fifo));
        } else if (!ch->to_ram && can_write) {
            fifo8_push(&s->tx_fifo, ldub_phys(as, ch->addr++));
        } else {
            continue;
        }
        ch->len--;
        return true;
    }
    return false;
}

/* Exchanges one byte with the chip. Returns false if it can't. */
static bool v3s_spi_step(V3sSpiState *s)
{
    uint32_t ctl = s->regs[SPI_TFR_CTL / 4];
    bool send = s->transferred < s->regs[SPI_XMIT_CNT / 4];
    bool receive = !send || !(ctl & TFR_CTL_DHB);
    uint8_t byte;

    if (!(ctl & TFR_CTL_XCH) ||
        !(s->regs[SPI_GBL_CTL / 4] & GBL_CTL_ENABLE)) {
        return false;
    }
    if (s->transferred >= s->regs[SPI_BURST_CNT / 4]) {
        s->transferred = 0;
        s->regs[SPI_TFR_CTL / 4] &= ~TFR_CTL_XCH;
        s->regs[SPI_INT_STA / 4] |= INT_TC;
        v3s_spi_update_cs(s);
        return false;
    }
    if ((send && fifo8_is_empty(&s->tx_fifo)) ||
        (receive && fifo8_is_full(&s->rx_fifo))) {
        return false;
    }

    byte = ssi_transfer(s->bus, send ? fifo8_pop(&s->tx_fifo) : 0);
    if (receive) {
        fifo8_push(&s->rx_fifo, byte);
    }
    s->transferred++;
    return true;
}

/* Moves as many bytes as possible, then updates the interrupts. */
static void v3s_spi_run(V3sSpiState *s)
{
    while (v3s_dma_step(s) || v3s_spi_step(s)) {
    }
    qemu_set_irq(s->spi_irq, (s->regs[SPI_INT_STA / 4] &
                              s->regs[SPI_INT_CTL / 4]) != 0);
    qemu_set_irq(s->dma_irq, (s->dma_irq_stat & s->dma_irq_en) != 0);
}

static void v3s_spi_soft_reset(V3sSpiState *s)
{
    memset(s->regs, 0, sizeof(s->regs));
    fifo8_reset(&s->tx_fifo);
    fifo8_reset(&s->rx_fifo);
    s->transferred = 0;
    v3s_spi_update_cs(s);
}

static uint64_t v3s_spi_read(void *opaque, hwaddr offset, unsigned size)
{
    V3sSpiState *s = opaque;
    uint8_t data[4];

    switch (offset) {
    case SPI_FIFO_STA:
        return fifo8_num_used(&s->rx_fifo) |
               fifo8_num_used(&s->tx_fifo) << 16;
    case SPI_RXDATA:
        if (fifo8_num_used(&s->rx_fifo) < size) {
            return 0;
        }
        fifo8_pop_buf(&s->rx_fifo, data, size);
        v3s_spi_run(s);
        return ldn_le_p(data, size);
    default:
        return offset < sizeof(s->regs) ? s->regs[offset / 4] : 0;
    }
}

static void v3s_spi_write(void *opaque, hwaddr offset, uint64_t value,
                          unsigned size)
{
    V3sSpiState *s = opaque;

    switch (offset) {
    case SPI_GBL_CTL:
        if (value & GBL_CTL_RST) {
            v3s_spi_soft_reset(s);
        }
        s->regs[offset / 4] = value & ~GBL_CTL_RST;
        break;
    case SPI_TFR_CTL:
        /* Writing 0 to XCH doesn't stop a transfer. */
        s->regs[offset / 4] = value | (s->regs[offset / 4] & TFR_CTL_XCH);
        v3s_spi_update_cs(s);
        break;
    case SPI_INT_STA:
        s->regs[offset / 4] &= ~value;
        break;
    case SPI_FIFO_CTL:
        if (value & FIFO_CTL_RF_RST) {
            fifo8_reset(&s->rx_fifo);
        }
        if (value & FIFO_CTL_TF_RST) {
            fifo8_reset(&s->tx_fifo);
        }
        s->regs[offset / 4] = value & ~(FIFO_CTL_RF_RST | FIFO_CTL_TF_RST);
        break;
    case SPI_TXDATA:
        /* The drivers only write single bytes. */
        if (!fifo8_is_full(&s->tx_fifo)) {
            fifo8_push(&s->tx_fifo, value);
        }
        break;
    default:
        if (offset < sizeof(s->regs)) {
            s->regs[offset / 4] = value;
        }
        break;
    }
    v3s_spi_run(s);
}

static const MemoryRegionOps v3s_spi_ops = {
    .read = v3s_spi_read,
    .write = v3s_spi_write,
    .endianness = DEVICE_LITTLE_ENDIAN,
    .valid.min_access_size = 1,
    .valid.max_access_size = 4,
};

static uint64_t v3s_dma_read(void *opaque, hwaddr offset, unsigned size)
{
    V3sSpiState *s = opaque;

    switch (offset) {
    case DMA_IRQ_EN:
        return s->dma_irq_en;
    case DMA_IRQ_STAT:
        return s->dma_irq_stat;
    default:
        return 0;
    }
}

static void v3s_dma_write(void *opaque, hwaddr offset, uint64_t value,
                          unsigned size)
{
    V3sSpiState *s = opaque;
    int channel = (offset - DMA_CHANNELS) / DMA_CHAN_SIZE;

    if (offset == DMA_IRQ_EN) {
        s->dma_irq_en = value;
    } else if (offset == DMA_IRQ_STAT) {
        s->dma_irq_stat &= ~value;
    } else if (offset >= DMA_CHANNELS && channel < DMA_NUM_CHANNELS) {
        V3sDmaChannel *ch = &s->dma[channel];

        switch (offset % DMA_CHAN_SIZE) {
        case DMA_CHAN_ENABLE:
            ch->enabled = value;
            ch->len = 0;
            break;
        case DMA_CHAN_LLI:
            ch->next = value;
            break;
        }
    }
    v3s_spi_run(s);
}

static const MemoryRegionOps v3s_dma_ops = {
    .read = v3s_dma_read,
    .write = v3s_dma_write,
    .endianness = DEVICE_LITTLE_ENDIAN,
    .valid.min_access_size = 4,
    .valid.max_access_size = 4,
};

static void v3s_spi_reset_hold(Object *obj, ResetType type)
{
    V3sSpiState *s = V3S_SPI(obj);

    v3s_spi_soft_reset(s);
    s->dma_irq_en = 0;
    s->dma_irq_stat = 0;
    memset(s->dma, 0, sizeof(s->dma));
    v3s_spi_run(s);
}

static void v3s_spi_realize(DeviceState *dev, Error **errp)
{
    V3sSpiState *s = V3S_SPI(dev);
    SysBusDevice *sbd = SYS_BUS_DEVICE(dev);

    memory_region_init_io(&s->spi_io, OBJECT(s), &v3s_spi_ops, s, "v3s-spi",
                          0x1000);
    memory_region_init_io(&s->dma_io, OBJECT(s), &v3s_dma_ops, s, "v3s-dma",
                          0x1000);
    sysbus_init_mmio(sbd, &s->spi_io);
    sysbus_init_mmio(sbd, &s->dma_io);
    sysbus_init_irq(sbd, &s->spi_irq);
    sysbus_init_irq(sbd, &s->dma_irq);
    sysbus_init_irq(sbd, &s->cs);

    s->bus = ssi_create_bus(dev, "spi");
    fifo8_create(&s->tx_fifo, FIFO_SIZE);
    fifo8_create(&s->rx_fifo, FIFO_SIZE);
}

static void v3s_spi_class_init(ObjectClass *klass, const void *data)
{
    DeviceClass *dc = DEVICE_CLASS(klass);
    ResettableClass *rc = RESETTABLE_CLASS(klass);

    dc->desc = "Allwinner V3s SPI0 controller";
    dc->realize = v3s_spi_realize;
    rc->phases.hold = v3s_spi_reset_hold;
}

static const TypeInfo v3s_spi_types[] = {
    {
        .name = TYPE_V3S_SPI,
        .parent = TYPE_SYS_BUS_DEVICE,
        .instance_size = sizeof(V3sSpiState),
        .class_init = v3s_spi_class_init,
    },
};

DEFINE_TYPES(v3s_spi_types)
