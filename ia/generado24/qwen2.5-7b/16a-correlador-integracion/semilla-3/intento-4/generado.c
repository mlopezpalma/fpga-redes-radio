#include <stdint.h>
#include "correlador.h"

int corr_inicia(uintptr_t base) {
    uint32_t id = CORRELADOR_REG(base, CORRELADOR_ID_OFS);
    if (id != CORRELADOR_ID_RESET) return -1;

    // Poner EN a 0 y a 1 para empezar un bloque de cero
    correlador_pon_ctrl_en(base, 0);
    correlador_pon_ctrl_en(base, 1);

    // Borrar BLOQUE y DESB
    correlador_borra_estado_bloque(base);
    correlador_borra_estado_desb(base);

    // Habilitar la interrupción
    uint32_t irq_en = CORRELADOR_REG(base, CORRELADOR_CTRL_OFS) | CORRELADOR_CTRL_IRQ_EN_MSK;
    correlador_pon_ctrl_irq_en(base, irq_en);

    return 0;
}

int corr_atiende(uintptr_t base) {
    // Comprobar si ha terminado un bloque
    uint32_t estado_bloque = CORRELADOR_REG(base, CORRELADOR_ESTADO_OFS);
    if (CORRELADOR_CAMPO(estado_bloque, CORRELADOR_ESTADO_BLOQUE_MSK)) return 1;

    // Comprobar si hubo desborde
    uint32_t estado_desb = CORRELADOR_REG(base, CORRELADOR_ESTADO_OFS);
    if (CORRELADOR_CAMPO(estado_desb, CORRELADOR_ESTADO_DESB_MSK)) return -1;

    return 0;
}
