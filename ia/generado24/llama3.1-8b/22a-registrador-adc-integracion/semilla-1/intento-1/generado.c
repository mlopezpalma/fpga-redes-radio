#include <stdint.h>
#include "registrador.h"

int reg_arranca(uintptr_t base, uint32_t f_clk, uint32_t f_muestreo, uint32_t longitud) {
    // Comprueba si el registrador está presente en la memoria
    if (registrador_comprueba(base) != REGISTRADOR_ID_RESET) {
        return -1;
    }

    // Calcula PERIODO
    uint32_t periodo = f_clk / f_muestreo;
    if (periodo < 33 * REGISTRADOR_DIVISOR_RESET + 2 || periodo > 0xFFFFFF) {
        return -1;
    }

    // Fija LONGITUD y borra PERDIDA
    registrador_pon_longitud_valor(base, longitud);
    registrador_borra_estado_perdida(base);

    // Habilita la interrupción
    uint32_t ctrl = registrador_ctrl_en(base) | REGISTRADOR_CTRL_IRQ_EN_MSK;
    registrador_pon_ctrl_en(base, ctrl);

    // Pone EN
    registrador_pon_ctrl_en(base, 1);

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
