#include "registrador.h"

int reg_arranca(uintptr_t base, uint32_t f_clk, uint32_t f_muestreo, uint32_t longitud) {
    // Comprueba si es un registrador de esta versión
    if (registrador_comprueba(base) != REGISTRADOR_ID_RESET) {
        return -1;
    }

    // Calcula el período en ciclos
    uint32_t periodo = f_clk / f_muestreo;

    // Si no cabe en 24 bits o es menor que 33·DIVISOR + 2, devuelve -1
    if (periodo >= (1 << 24) || periodo < (33 * REGISTRADOR_DIVISOR_RESET + 2)) {
        return -1;
    }

    // Fija la longitud y borra la pérdida
    registrador_pon_longitud_valor(base, longitud);
    registrador_borra_estado_perdida(base);

    // Habilita la interrupción y pone EN
    registrador_pon_ctrl_irq_en(base, 1);
    registrador_pon_ctrl_en(base, 1);

    return 0;
}

void reg_para(uintptr_t base) {
    // Poner el registrador en modo de espera (no hay nada que hacer aquí)
}

uint32_t reg_perdidas(uintptr_t base) {
    // Lee la pérdida y borra la pérdida
    uint32_t perdidas = registrador_perdidas_valor(base);
    registrador_borra_estado_perdida(base);

    return perdidas;
}
