#include <stdint.h>

int reg_arranca(uintptr_t base, uint32_t f_clk, uint32_t f_muestreo, uint32_t longitud) {
    int ret = -1;

    // Comprobar ID
    if (REGISTRADOR_REG(base, REGISTRADOR_ID_OFS) != REGISTRADOR_ID_RESET) return ret;

    // Calcular PERIODO
    uint32_t periodo = f_clk / f_muestreo;
    if ((periodo > 0xFFFFFF) || (periodo < (33 * 2 + 2))) return ret; // 33·DIVISOR + 2

    // Fijar LONGITUD
    REGISTRADOR_REG(base, REGISTRADOR_LONGITUD_OFS) = longitud & REGISTRADOR_LONGITUD_VALOR_MSK;

    // Borra PERDIDA
    REGISTRADOR_REG(base, REGISTRADOR_ESTADO_OFS) &= ~REGISTRADOR_ESTADO_PERDIDA_MSK;

    // Habilita la interrupción y pone EN
    uint32_t ctrl = REGISTRADOR_REG(base, REGISTRADOR_CTRL_OFS);
    ctrl |= (1 << REGISTRADOR_CTRL_IRQ_EN_POS); // IRQ_EN
    ctrl |= (1 << REGISTRADOR_CTRL_EN_POS);    // EN
    REGISTRADOR_REG(base, REGISTRADOR_CTRL_OFS) = ctrl;

    return (periodo & REGISTRADOR_PERIODO_VALOR_MSK) >> REGISTRADOR_PERIODO_VALOR_POS;
}

void reg_para(uintptr_t base) {
    // Deshabilita la interrupción y pone EN a 0
    uint32_t ctrl = REGISTRADOR_REG(base, REGISTRADOR_CTRL_OFS);
    ctrl &= ~(1 << REGISTRADOR_CTRL_IRQ_EN_POS); // IRQ_EN
    ctrl &= ~(1 << REGISTRADOR_CTRL_EN_POS);     // EN
    REGISTRADOR_REG(base, REGISTRADOR_CTRL_OFS) = ctrl;
}

uint32_t reg_perdidas(uintptr_t base) {
    return (REGISTRADOR_REG(base, REGISTRADOR_PERDIDAS_OFS) & REGISTRADOR_PERDIDAS_OFS);
}
