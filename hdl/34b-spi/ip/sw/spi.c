/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "spi.h"

int spi_comprueba(uintptr_t base)
{
    return SPI_REG(base, SPI_ID_OFS) == SPI_ID ? 0 : -1;
}

uint32_t spi_modo_cpha(uintptr_t base)
{
    return SPI_CAMPO(SPI_REG(base, SPI_MODO_OFS), SPI_MODO_CPHA);
}

void spi_pon_modo_cpha(uintptr_t base, uint32_t v)
{
    uint32_t r = SPI_REG(base, SPI_MODO_OFS);   /* un w1c a 1 se borraría */
    SPI_REG(base, SPI_MODO_OFS) = (r & ~SPI_MODO_CPHA_MSK) | SPI_PON(SPI_MODO_CPHA, v);
}

uint32_t spi_modo_cpol(uintptr_t base)
{
    return SPI_CAMPO(SPI_REG(base, SPI_MODO_OFS), SPI_MODO_CPOL);
}

void spi_pon_modo_cpol(uintptr_t base, uint32_t v)
{
    uint32_t r = SPI_REG(base, SPI_MODO_OFS);   /* un w1c a 1 se borraría */
    SPI_REG(base, SPI_MODO_OFS) = (r & ~SPI_MODO_CPOL_MSK) | SPI_PON(SPI_MODO_CPOL, v);
}

uint32_t spi_div_valor(uintptr_t base)
{
    return SPI_CAMPO(SPI_REG(base, SPI_DIV_OFS), SPI_DIV_VALOR);
}

void spi_pon_div_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = SPI_REG(base, SPI_DIV_OFS);   /* un w1c a 1 se borraría */
    SPI_REG(base, SPI_DIV_OFS) = (r & ~SPI_DIV_VALOR_MSK) | SPI_PON(SPI_DIV_VALOR, v);
}

uint32_t spi_estado_listo(uintptr_t base)
{
    return SPI_CAMPO(SPI_REG(base, SPI_ESTADO_OFS), SPI_ESTADO_LISTO);
}

uint32_t spi_estado_ocup_rx(uintptr_t base)
{
    return SPI_CAMPO(SPI_REG(base, SPI_ESTADO_OFS), SPI_ESTADO_OCUP_RX);
}
