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
    registrador_borra_estado_perdida(base);

    // Habilita la interrupción y pone EN
    registrador_pon_ctrl_irq_en(base, 1);
    registrador_pon_ctrl_en(base, 1);

    return (periodo & REGISTRADOR_PERIODO_VALOR_MSK) >> REGISTRADOR_PERIODO_VALOR_POS;
}

void reg_para(uintptr_t base) {
    // Deshabilita la interrupción y pone EN a 0
    registrador_pon_ctrl_irq_en(base, 0);
    registrador_pon_ctrl_en(base, 0);
}

uint32_t reg_perdidas(uintptr_t base) {
    return registrador_perdidas_valor(base) & REGISTRADOR_PERDIDAS_OFS;
}
