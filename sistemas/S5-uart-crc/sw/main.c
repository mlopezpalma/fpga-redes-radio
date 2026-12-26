/* S5: la UART recibe un mensaje con su CRC-32 y el CRC de 34c lo comprueba al vuelo. El mensaje sale de la DDR por
 * el DMA hacia el emisor de la UART; con txd unida a rxd vuelve por el receptor y entra en el CRC. Drivers generados
 * de 34a y 34c; las bases, de direcciones.h (evidencia de Vivado). */
#include <stdint.h>
#include "direcciones.h"
#include "dma.h"
#include "uart.h"
#include "crc.h"

static uint8_t mensaje[64] __attribute__((aligned(64))) = "123456789";

static uint32_t crc32(const uint8_t *p, uint32_t n)   /* el de zlib, para añadirlo al mensaje */
{
    uint32_t c = 0xFFFFFFFFu, k;
    while (n--) {
        c ^= *p++;
        for (k = 0; k < 8; k++)
            c = (c >> 1) ^ (0xEDB88320u & -(c & 1u));
    }
    return ~c;
}

int main(void)
{
    uint32_t n = 9, c, k;
    if (uart_comprueba(BASE_UART) || crc_comprueba(BASE_CRC))
        return 1;
    c = crc32(mensaje, n);
    for (k = 0; k < 4; k++)
        mensaje[n++] = (uint8_t)(c >> (8 * k));   /* el CRC, el byte menos significativo primero */
    uart_borra_estado_err(BASE_UART);
    uart_borra_estado_desb(BASE_UART);
    crc_dispara_ctrl_inicio(BASE_CRC);            /* empieza un mensaje */
    dma_envia(BASE_DMA, mensaje, n);
    while (!dma_mm2s_acabado(BASE_DMA) || !uart_estado_tx_listo(BASE_UART) || uart_ocup_rx_valor(BASE_UART))
        ;
    for (k = 0; k < 100000; k++)                  /* el último byte aún está en la línea: unos 90 µs a 115 200 Bd */
        (void)uart_estado_rx(BASE_UART);
    if (uart_estado_err(BASE_UART) || uart_estado_desb(BASE_UART))
        return 2;
    return crc_estado_residuo_ok(BASE_CRC) ? 0 : 3;   /* el residuo del CRC-32: llegó sin errores */
}
