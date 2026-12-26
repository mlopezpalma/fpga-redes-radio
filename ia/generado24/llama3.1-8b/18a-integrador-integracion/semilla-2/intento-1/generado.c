#include "integrador.h"

int integ_inicia(uintptr_t base, int restar) {
    // Comprueba el ID
    if (INTEGRADOR_REG(base, INTEGRADOR_ID_OFS) != INTEGRADOR_ID_RESET) {
        return -1;
    }

    // Borra el acumulador (EN a 0 y a 1)
    INTEGRADOR_REG(base, INTEGRADOR_ACUM_OFS) = 0;

    // Fija RESTA
    if (restar) {
        INTEGRADOR_pon_ctrl_resta(base, INTEGRADOR_PON(INTEGRADOR_CTRL_RESTA_POS, 1));
    }

    // Borra SATURO
    integrador_borra_estado_saturo(base);

    // Habilita la interrupción
    INTEGRADOR_pon_ctrl_irq_en(base, INTEGRADOR_PON(INTEGRADOR_CTRL_IRQ_EN_POS, 1));

    return 0;
}

int32_t integ_lee(uintptr_t base) {
    uint32_t acum = INTEGRADOR_REG(base, INTEGRADOR_ACUM_OFS);
    return (acum >> 12) ? -(int32_t)(~(acum & 0xFFFFF)) : (int32_t)(acum & 0xFFFFF);
}

int integ_saturo(uintptr_t base) {
    int sat = INTEGRADOR_CAMPO(INTEGRADOR_REG(base, INTEGRADOR_ESTADO_OFS), INTEGRADOR_ESTADO_SATURO_POS);
    integrador_borra_estado_saturo(base);
    return sat;
}
