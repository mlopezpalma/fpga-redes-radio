/* S2: micrófono PDM, FIR, eco y sonómetro. Pone el eco (retardo y realimentación), arranca el micrófono y recoge
 * por el DMA 16 niveles en 1/16 dB (con signo). Drivers generados de 30b, 26a, 31a y 30c; las bases, de
 * direcciones.h (evidencia de Vivado). */
#include <stdint.h>
#include "direcciones.h"
#include "dma.h"
#include "pdm_pcm.h"
#include "fir.h"
#include "eco.h"
#include "sonometro.h"

#define N 16
static int16_t niveles[N] __attribute__((aligned(64)));

int main(void)
{
    uint32_t k;
    int32_t suma = 0;
    if (pdm_pcm_comprueba(BASE_MIC) || fir_comprueba(BASE_FIR) || eco_comprueba(BASE_ECO) ||
        sonometro_comprueba(BASE_SON))
        return 1;
    eco_pon_retardo_valor(BASE_ECO, 2400);        /* 50 ms a 48 kS/s */
    eco_pon_ganancia_valor(BASE_ECO, 16384);      /* g = 0,5 en Q1.15 */
    dma_recibe(BASE_DMA, niveles, sizeof niveles);
    pdm_pcm_borra_estado_desb(BASE_MIC);
    pdm_pcm_pon_ctrl_en(BASE_MIC, 1);
    while (!dma_s2mm_acabado(BASE_DMA))
        ;
    if (pdm_pcm_estado_desb(BASE_MIC) || sonometro_estado_desb(BASE_SON))
        return 2;
    for (k = 0; k < N; k++)
        suma += niveles[k];
    return suma / (int32_t)N < -16 * 90 ? 3 : 0;  /* por debajo de −90 dBFS: el micrófono no da señal */
}
