#include "integrador.h"

int integrador_comprueba(uintptr_t base) {
    // Comprueba el ID
    if (INTEGRADOR_REG(base, INTEGRADOR_ID_OFS) != INTEGRADOR_ID_RESET) {
        return -1;
    }

    return 0;
}

void integrador_pon_ctrl_en(uintptr_t base, uint32_t v) {
    INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS) = v & INTEGRADOR_CTRL_EN_MSK;
}

uint32_t integrador_ctrl_en(uintptr_t base) {
    return (INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS) >> INTEGRADOR_CTRL_EN_POS) & INTEGRADOR_CTRL_EN_MSK;
}

void integrador_pon_ctrl_resta(uintptr_t base, uint32_t v) {
    INTEGRATOR_REG(base, INTEGRADOR_CTRL_OFS) = (INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS) & ~INTEGRADOR_CTRL_RESTA_MSK) | (v << INTEGRADOR_CTRL_RESTA_POS);
}

uint32_t integrador_ctrl_resta(uintptr_t base) {
    return (INTEGRATOR_REG(base, INTEGRADOR_CTRL_OFS) >> INTEGRADOR_CTRL_RESTA_POS) & INTEGRADOR_CTRL_RESTA_MSK;
}

void integrador_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    INTEGRATOR_REG(base, INTEGRADOR_CTRL_OFS) = (INTEGRATOR_REG(base, INTEGRADOR_CTRL_OFS) & ~INTEGRADOR_CTRL_IRQ_EN_MSK) | (v << INTEGRATOR_CTRL_IRQ_EN_POS);
}

uint32_t integrador_ctrl_irq_en(uintptr_t base) {
    return (INTEGRATOR_REG(base, INTEGRATOR_CTRL_OFS) >> INTEGRATOR_CTRL_IRQ_EN_POS) & INTEGRATOR_CTRL_IRQ_EN_MSK;
}

void integrador_borra_estado_saturo(uintptr_t base) {
    INTEGRATOR_REG(base, INTEGRATOR_ESTADO_OFS) = 0;
}

uint32_t integrador_estado_saturo(uintptr_t base) {
    return (INTEGRATOR_REG(base, INTEGRATOR_ESTADO_OFS) >> INTEGRATOR_ESTADO_SATURO_POS) & INTEGRATOR_ESTADO_SATURO_MSK;
}

void integrador_pon_estado_saturo(uintptr_t base, uint32_t v) {
    INTEGRATOR_REG(base, INTEGRATOR_ESTADO_OFS) = (INTEGRATOR_REG(base, INTEGRATOR_ESTADO_OFS) & ~INTEGRATOR_ESTADO_SATURO_MSK) | (v << INTEGRATOR_ESTADO_SATURO_POS);
}

uint32_t integrador_estado_sat(uintptr_t base) {
    return (INTEGRATOR_REG(base, INTEGRATOR_ESTADO_OFS) >> INTEGRATOR_ESTADO_SATURO_POS) & INTEGRATOR_ESTADO_SATURO_MSK;
}

int integ_inicia(uintptr_t base, int restar) {
    // Comprueba el ID
    if (integrador_comprueba(base)) {
        return -1;
    }

    // Borra el acumulador (EN a 0 y a 1)
    INTEGRATOR_REG(base, INTEGRATOR_ACUM_OFS) = 0;

    // Fija RESTA
    if (restar) {
        integrador_pon_ctrl_resta(base, 1);
    }

    // Borra SATURO
    integrador_borra_estado_saturo(base);

    // Habilita la interrupción
    integrador_pon_ctrl_irq_en(base, 1);

    return 0;
}

int32_t integ_lee(uintptr_t base) {
    uint32_t acum = INTEGRATOR_REG(base, INTEGRATOR_ACUM_OFS);
    return (acum >> 12) ? -(int32_t)(~(acum & 0xFFFFF)) : (int32_t)(acum & 0xFFFFF);
}

int integ_saturo(uintptr_t base) {
    int sat = integrador_estado_sat(base);
    integrador_borra_estado_saturo(base);
    return sat;
}
