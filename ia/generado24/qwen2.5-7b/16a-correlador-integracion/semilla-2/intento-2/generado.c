#include <stdint.h>
#include "correlador.h"

int corr_inicia(uintptr_t base) {
    uint32_t id = CORRELADOR_REG(base, CORRELADOR_ID_OFS);
    if (id != CORRELADOR_ID_RESET) return -1; // ID incorrecto

    uint32_t ctrl = CORRELADOR_REG(base, CORRELADOR_CTRL_OFS);
    if ((ctrl & CORRELADOR_CTRL_EN_MSK) == 0) {
        // Poner EN a 0
        ctrl &= ~CORRELADOR_CTRL_EN_MSK;
        correlador_pon_ctrl_en(base, ctrl);

        // Poner EN a 1 para empezar un bloque de cero
        ctrl |= CORRELADOR_CTRL_EN_MSK;
        correlador_pon_ctrl_en(base, ctrl);
    }

    // Borra BLOQUE y DESB
    correlador_borra_estado_bloque(base);
    correlador_borra_estado_desb(base);

    // Habilita la interrupción
    uint32_t irq_en = CORRELADOR_REG(base, CORRELADOR_CTRL_OFS) | CORRELADOR_CTRL_IRQ_EN_MSK;
    correlador_pon_ctrl_irq_en(base, irq_en);

    return 0; // Inicializado correctamente
}

int corr_atiende(uintptr_t base) {
    uint32_t estado = CORRELADOR_REG(base, CORRELADOR_ESTADO_OFS);
    if ((estado & CORRELADOR_CTRL_EN_MSK) == 0) return 0; // No está en modo de operación

    uint32_t bloque = CORRELADOR_CAMPO(estado, CORRELADOR_ESTADO_BLOQUE);
    uint32_t desb = CORRELADOR_CAMPO(estado, CORRELADOR_ESTADO_DESB);

    if (desb != 0) return -1; // Hubo desborde

    if (bloque != 0) {
        // Borra BLOQUE
        correlador_borra_estado_bloque(base);
        return 1; // Ha terminado un bloque
    }

    return 0; // No era suya
}
