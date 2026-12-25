#include <stdint.h>
#include "registrador.h"

int reg_arranca(uintptr_t base, uint32_t f_clk, uint32_t f_muestreo, uint32_t longitud) {
    // Comprueba si el registrador está presente en la memoria
    if (registrador_comprueba(base) != REGISTRADOR_ID_RESET) {
        return -1;
    }

    // Calcula PERIODO
    uint32_t periodo = f_clk / f_muestreo;
    if (periodo < 33 * REGISTRADOR_DIVISOR_VALOR_MSK + 2 || periodo > REGISTRADOR_PERIODO_VALOR_MSK) {
        return -1;
    }

    // Fija LONGITUD y borra PERDIDA
    registrador_pon_longitud_valor(base, longitud);
    registrador_borra_estado_perdida(base);

    // Habilita la interrupción
    uint32_t ctrl = REGISTRADOR_CAMPO(registrador_ctrl_irq_en(base), REGISTRADOR_CTRL_IRQ_EN_MSK) | (1 << REGISTRADOR_CTRL_IRQ_EN_POS);
    registrador_pon_ctrl_en(base, ctrl);

    // Pone EN
    registrador_pon_ctrl_en(base, 1 << REGISTRADOR_CTRL_EN_POS);

    return 0;
}

void reg_para(uintptr_t base) {
    // No hay acciones específicas para esta función
}

uint32_t reg_perdidas(uintptr_t base) {
    uint32_t perdidas = registrador_perdidas_valor(base);
    registrador_borra_estado_perdida(base);
    return perdidas;
}
