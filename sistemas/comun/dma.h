/* AXI DMA 7.1 de AMD en modo simple (sin scatter-gather): los registros que usan los ejemplos de sistemas/.
 * Desplazamientos y bits de la tabla de registros de la guía PG021 (AXI DMA v7.1, «Register Space»). */
#ifndef SISTEMAS_DMA_H
#define SISTEMAS_DMA_H
#include <stdint.h>

#define DMA_MM2S_DMACR  0x00u   /* control del canal memoria → flujo */
#define DMA_MM2S_DMASR  0x04u   /* estado */
#define DMA_MM2S_SA     0x18u   /* dirección de origen (32 bits bajos) */
#define DMA_MM2S_SA_MSB 0x1Cu
#define DMA_MM2S_LENGTH 0x28u   /* bytes: escribirlo arranca la transferencia */
#define DMA_S2MM_DMACR  0x30u   /* control del canal flujo → memoria */
#define DMA_S2MM_DMASR  0x34u
#define DMA_S2MM_DA     0x48u   /* dirección de destino */
#define DMA_S2MM_DA_MSB 0x4Cu
#define DMA_S2MM_LENGTH 0x58u   /* bytes del búfer; al acabar (tlast), los recibidos */
#define DMA_CR_RS       (1u << 0)
#define DMA_CR_IOC_IRQ  (1u << 12)
#define DMA_SR_IDLE     (1u << 1)
#define DMA_SR_IOC_IRQ  (1u << 12)

#define DMA_REG(base, ofs) (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))

/* Con caché de datos y el puerto HP (no coherente), el búfer se limpia antes de enviarlo y se invalida antes de
 * leerlo (Xil_DCacheFlushRange y Xil_DCacheInvalidateRange en una aplicación de Vitis). Aquí, un gancho vacío. */
#ifndef CACHE_LIMPIA
#define CACHE_LIMPIA(p, n) ((void)(p), (void)(n))
#endif

static inline void dma_envia(uintptr_t base, const void *buf, uint32_t bytes)
{
    uint64_t a = (uint64_t)(uintptr_t)buf;
    CACHE_LIMPIA(buf, bytes);
    DMA_REG(base, DMA_MM2S_DMACR) = DMA_CR_RS | DMA_CR_IOC_IRQ;
    DMA_REG(base, DMA_MM2S_SA) = (uint32_t)a;
    DMA_REG(base, DMA_MM2S_SA_MSB) = (uint32_t)(a >> 32);
    DMA_REG(base, DMA_MM2S_LENGTH) = bytes;
}

static inline void dma_recibe(uintptr_t base, void *buf, uint32_t bytes)
{
    uint64_t a = (uint64_t)(uintptr_t)buf;
    CACHE_LIMPIA(buf, bytes);
    DMA_REG(base, DMA_S2MM_DMACR) = DMA_CR_RS | DMA_CR_IOC_IRQ;
    DMA_REG(base, DMA_S2MM_DA) = (uint32_t)a;
    DMA_REG(base, DMA_S2MM_DA_MSB) = (uint32_t)(a >> 32);
    DMA_REG(base, DMA_S2MM_LENGTH) = bytes;
}

static inline int dma_mm2s_acabado(uintptr_t base) { return (DMA_REG(base, DMA_MM2S_DMASR) & DMA_SR_IDLE) != 0; }
static inline int dma_s2mm_acabado(uintptr_t base) { return (DMA_REG(base, DMA_S2MM_DMASR) & DMA_SR_IDLE) != 0; }
static inline uint32_t dma_s2mm_recibidos(uintptr_t base) { return DMA_REG(base, DMA_S2MM_LENGTH); }
#endif
