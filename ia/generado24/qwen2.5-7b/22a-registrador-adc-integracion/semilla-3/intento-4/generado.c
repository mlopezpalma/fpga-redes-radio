#include <stdint.h>
#include "registrador.h"

int reg_arranca(uintptr_t base, uint32_t f_clk, uint32_t f_muestreo, uint32_t longitud) {
    if (registrador_comprueba(base) != REGISTRADOR_ID_RESET) return -1;
    
    uint32_t periodo = f_clk / f_muestreo;
    if ((periodo < 0x80000 || periodo > 0xFFFFFF) || (((periodo >> 5) & 0x7F) >= 0x40)) return -1;

    registrador_pon_periodo_valor(base, periodo);
    registrador_pon_longitud_valor(base, longitud);
    registrador_borra_estado_perdida(base);
    registrador_pon_ctrl_irq_en(base, 2); // REGISTRADOR_CTRL_IRQ_EN_MSK es 4
    registrador_pon_ctrl_en(base, 1); // REGISTRADOR_CTRL_EN_MSK es 1

    return 0;
}

void reg_para(uintptr_t base) {
    registrador_pon_ctrl_en(base, 0);
}

uint32_t reg_perdidas(uintptr_t base) {
    return registrador_perdidas_valor(base);
}
