/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 34b-spi: Maestro SPI. Igual en cualquier procesador: solo cambia la base. */
#ifndef SPI_H
#define SPI_H
#include <stdint.h>

#define SPI_TAMANO 0x10u
#define SPI_ID 0x34B00100u

/* ID: Identificador: 34B, versión 1.0 */
#define SPI_ID_OFS 0x00u
#define SPI_ID_RESET 0x34B00100u

/* MODO: Modo SPI */
#define SPI_MODO_OFS 0x04u
#define SPI_MODO_CPHA_POS 0u
#define SPI_MODO_CPHA_MSK 0x00000001u
#define SPI_MODO_CPOL_POS 1u
#define SPI_MODO_CPOL_MSK 0x00000002u

/* DIV: Medio periodo de SCK en ciclos (≥ 1) */
#define SPI_DIV_OFS 0x08u
#define SPI_DIV_RESET 0x00000032u
#define SPI_DIV_VALOR_POS 0u
#define SPI_DIV_VALOR_MSK 0x000000FFu

/* ESTADO: Estado */
#define SPI_ESTADO_OFS 0x0Cu
#define SPI_ESTADO_LISTO_POS 0u
#define SPI_ESTADO_LISTO_MSK 0x00000001u
#define SPI_ESTADO_OCUP_RX_POS 8u
#define SPI_ESTADO_OCUP_RX_MSK 0x00001F00u

/* acceso: base es la dirección del periférico para el procesador */
#define SPI_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define SPI_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define SPI_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un spi de esta versión; -1 si no */
int spi_comprueba(uintptr_t base);
uint32_t spi_modo_cpha(uintptr_t base);
void spi_pon_modo_cpha(uintptr_t base, uint32_t v);
uint32_t spi_modo_cpol(uintptr_t base);
void spi_pon_modo_cpol(uintptr_t base, uint32_t v);
uint32_t spi_div_valor(uintptr_t base);
void spi_pon_div_valor(uintptr_t base, uint32_t v);
uint32_t spi_estado_listo(uintptr_t base);
uint32_t spi_estado_ocup_rx(uintptr_t base);

#endif
