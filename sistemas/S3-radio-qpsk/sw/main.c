/* S3: modulador y demodulador QPSK en bucle. Manda N símbolos por el DMA, recoge N muestras de decisión
 * (zi | zq << 16) y cuenta cuántos símbolos decididos coinciden con los enviados (retardo de la cascada de los dos
 * RRC: RETARDO símbolos). Con los drivers generados de 46a y 46b; las bases, de direcciones.h (evidencia de Vivado). */
#include <stdint.h>
#include "direcciones.h"
#include "dma.h"
#include "mod_qpsk.h"
#include "demod_qpsk.h"

#define N 1024              /* = el tlast del adaptador paq: una sola transferencia */
#define RETARDO 6           /* (25 − 1) / 4: hdl/46b-demod-qpsk/modelo.py */

static uint8_t simbolos[N] __attribute__((aligned(64)));
static uint32_t z[N] __attribute__((aligned(64)));

static unsigned decide(uint32_t p)  /* 2·(zi < 0) + (zq < 0), como el modelo */
{
    return 2u * ((p >> 15) & 1u) + ((p >> 31) & 1u);
}

int main(void)
{
    uint32_t lfsr = 0xACE1u, k, buenos = 0;
    if (mod_qpsk_comprueba(BASE_MODQ) || demod_qpsk_comprueba(BASE_DEMQ))
        return 1;
    for (k = 0; k < N; k++) {                     /* símbolos de un LFSR de 16 bits */
        lfsr = (lfsr >> 1) ^ (-(lfsr & 1u) & 0xB400u);
        simbolos[k] = (uint8_t)(lfsr & 3u);
    }
    mod_qpsk_pon_ctrl_en(BASE_MODQ, 0);           /* el modulador, parado mientras se llena su FIFO */
    mod_qpsk_borra_estado_subd(BASE_MODQ);
    mod_qpsk_borra_estado_desb(BASE_MODQ);
    demod_qpsk_borra_estado_desb(BASE_DEMQ);
    dma_recibe(BASE_DMA, z, sizeof z);            /* armado antes: el modulador no se puede parar */
    dma_envia(BASE_DMA, simbolos, sizeof simbolos);
    mod_qpsk_pon_ctrl_en(BASE_MODQ, 1);
    while (!dma_s2mm_acabado(BASE_DMA))
        ;
    mod_qpsk_pon_ctrl_en(BASE_MODQ, 0);
    if (mod_qpsk_estado_desb(BASE_MODQ) || demod_qpsk_estado_desb(BASE_DEMQ))
        return 2;                                 /* se perdió alguna muestra: la salida no siguió el ritmo */
    for (k = RETARDO; k < N; k++)
        buenos += decide(z[k]) == simbolos[k - RETARDO];
    return buenos == N - RETARDO ? 0 : 3;
}
