/* S4: enlace 8b/10b de punta a punta. Manda bytes (con comas K.28.5) por el DMA, espera a que el alineador se
 * enganche y recoge los bytes decodificados con sus errores. Drivers generados de 36a y 36b; las bases, de
 * direcciones.h (evidencia de Vivado). */
#include <stdint.h>
#include "direcciones.h"
#include "dma.h"
#include "c8b10b.h"
#include "alineador.h"

#define N 1024
#define PAQUETE 64          /* tlast cada 64 palabras (el adaptador paq) */
#define K28_5 0x1BCu        /* 0xBC con la marca K en el bit 8 */

static uint16_t tx[N] __attribute__((aligned(64)));
static uint16_t rx[N] __attribute__((aligned(64)));

int main(void)
{
    uint32_t k, malos = 0;
    if (c8b10b_comprueba(BASE_C8B) || alineador_comprueba(BASE_ALI))
        return 1;
    for (k = 0; k < N; k++)
        tx[k] = (k < 4 || k % 50 == 0) ? K28_5 : (uint16_t)(k * 37u & 0xFFu);
    dma_recibe(BASE_DMA, rx, PAQUETE * sizeof rx[0]);
    dma_envia(BASE_DMA, tx, sizeof tx);
    for (k = PAQUETE; k <= N; k += PAQUETE) {     /* un paquete de 64 por transferencia */
        while (!dma_s2mm_acabado(BASE_DMA))
            ;
        if (k < N)
            dma_recibe(BASE_DMA, &rx[k], PAQUETE * sizeof rx[0]);
    }
    if (!alineador_estado_bloqueado(BASE_ALI))
        return 2;
    /* desde la primera coma, ningún error de código ni de disparidad (bits 9 y 10 de cada palabra) */
    c8b10b_borra_estado_err_cod(BASE_C8B);
    c8b10b_borra_estado_err_disp(BASE_C8B);
    for (k = 8; k < N; k++)
        malos += (rx[k] >> 9) & 3u;
    return (int)(malos != 0) * 3 + (int)(alineador_estado_desfase(BASE_ALI) > 9u);
}
