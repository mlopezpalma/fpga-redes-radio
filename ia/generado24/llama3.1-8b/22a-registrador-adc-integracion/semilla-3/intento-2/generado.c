#include <stdint.h>
#include "registrador.h"

int reg_arranca(uintptr_t base, uint32_t f_clk, uint32_t f_muestreo, uint32_t longitud) {
    if (registrador_comprueba(base) != REGISTRADOR_ID_RESET) {
        return -1; // ID no coincide
    }

    uint32_t periodo = (f_clk + f_muestreo - 1) / f_muestreo;
    if (periodo < 33 * REGISTRADOR_DIVISOR_VALOR_MSK + 2 || periodo > REGISTRADOR_PERIODO_VALOR_MSK) {
        return -1; // PERIODO no cabe en 24 bits o es menor que el tiempo de una conversión y un ciclo de reposo
    }

    registrador_pon_periodo_valor(base, periodo);

    registrador_pon_longitud_valor(base, longitud);
    registrador_borra_estado_perdida(base);

    registrador_pon_ctrl_irq_en(base, 1); // Habilita la interrupción

    return 0;
}

void reg_para(uintptr_t base) {
    // No hay nada que hacer aquí
}

uint32_t reg_perdidas(uintptr_t base) {
    uint32_t perdidas = registrador_perdidas_valor(base);
    registrador_borra_estado_perdida(base); // Borra el estado de pérdida
    return perdidas;
}
