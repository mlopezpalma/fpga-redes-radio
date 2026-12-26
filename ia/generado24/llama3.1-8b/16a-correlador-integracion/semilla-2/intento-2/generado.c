#include <stdint.h>
#include "correlador.h"

int corr_inicia(uintptr_t base) {
    // Comprueba si es un correlador de esta versión
    if (correlador_comprueba(base) != 0) {
        return -1;
    }

    // Pone EN a 0 para empezar un bloque de cero
    uint32_t ctrl = CORRELADOR_REG(base, CORRELADOR_CTRL_OFS);
    uint32_t en = 0;
    correlador_pon_ctrl_en(base, en);

    // Borra BLOQUE y DESB
    correlador_borra_estado_bloque(base);
    correlador_borra_estado_desb(base);

    // Habilita la interrupción
    uint32_t irq_en = CORRELADOR_PON(CORRELADOR_CTRL_IRQ_EN_POS, 1) | (ctrl & ~CORRELADOR_CTRL_IRQ_EN_MSK);
    correlador_pon_ctrl_irq_en(base, irq_en);

    return 0;
}

int corr_atiende(uintptr_t base) {
    // Lee el estado actual
    uint32_t estado = CORRELADOR_REG(base, CORRELADOR_ESTADO_OFS);
    uint32_t bloque = (estado & CORRELADOR_ESTADO_BLOQUE_MSK) >> CORRELADOR_ESTADO_BLOQUE_POS;
    uint32_t desb = (estado & CORRELADOR_ESTADO_DESB_MSK) >> CORRELADOR_ESTADO_DESB_POS;

    // Si ha terminado un bloque
    if (bloque == 0) {
        return 1;
    }

    // Si hubo desborde
    if (desb != 0) {
        return -1;
    }

    // Borra lo que ha visto
    correlador_borra_estado_bloque(base);
    correlador_borra_estado_desb(base);

    return 0;
}
