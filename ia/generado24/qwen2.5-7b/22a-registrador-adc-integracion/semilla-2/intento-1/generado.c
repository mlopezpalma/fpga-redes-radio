#include <stdint.h>
#include "registrador.h"

int reg_arranca(uintptr_t base, uint32_t f_clk, uint32_t f_muestreo, uint32_t longitud)
{
    // Comprobar el ID
    if (REGISTRADOR_REG(base, REGISTRADOR_ID_OFS) != REGISTRADOR_ID_RESET) {
        return -1;
    }

    // Calcular PERIODO
    uint32_t periodo = f_clk / f_muestreo;
    if ((periodo < 33 * (REGISTRADOR_DIVISOR_VALOR_MSK >> REGISTRADOR_DIVISOR_VALOR_POS) + 2) || (periodo > (REGISTRADOR_PERIODO_VALOR_MSK >> REGISTRADOR_PERIODO_VALOR_POS))) {
        return -1;
    }
    registrador_pon_periodo_valor(base, periodo);

    // Fijar LONGITUD
    if ((longitud & REGISTRADOR_LONGITUD_VALOR_MSK) != longitud) {
        return -1; // Longitud fuera de rango
    }
    registrador_pon_longitud_valor(base, longitud);

    // Borrar PERDIDA
    registrador_borra_estado_perdida(base);

    // Habilitar la interrupción y poner EN
    registrador_pon_ctrl_irq_en(base, 1);
    registrador_pon_ctrl_en(base, 1);

    return 0;
}

void reg_para(uintptr_t base)
{
    // Deshabilitar el control de interrupturas y EN
    registrador_pon_ctrl_irq_en(base, 0);
    registrador_pon_ctrl_en(base, 0);
}

uint32_t reg_perdidas(uintptr_t base)
{
    return registrador_perdidas_valor(base);
}
