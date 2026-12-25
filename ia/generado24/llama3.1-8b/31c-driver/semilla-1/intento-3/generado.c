#include "clasificador.h"

void cl_inicia(uintptr_t base) {
    if (clasificador_comprueba(base)) {
        clasificador_pon_ctrl_irq_en(base, CLASIFICADOR_PON(CLASIFICADOR_CTRL, CLASIFICADOR_CTRL_IRQ_EN_MSK));
        clasificador_borra_estado_trama(base);
        clasificador_borra_estado_desb(base);
    }
}

int cl_irq(uintptr_t base, uint32_t *cuenta) {
    clasificador_reg(base, CLASIFICADOR_ESTADO_OFS) = CLASIFICADOR_PON(CLASIFICADOR_ESTADO, CLASIFICADOR_ESTADO_TRAMA_MSK);
    clasificador_borra_estado_trama(base);
    if (clasificador_estado_desb(base)) {
        clasificador_borra_estado_desb(base);
        return -1;
    }
    uint32_t estado = clasificador_reg(base, CLASIFICADOR_ESTADO_OFS);
    if (clasificador_clase_valor(base) == 0u) {
        cuenta[0]++;
    } else if (clasificador_clase_valor(base) == 1u) {
        cuenta[1]++;
    } else if (clasificador_clase_valor(base) == 2u) {
        cuenta[2]++;
    } else if (clasificador_clase_valor(base) == 3u) {
        cuenta[3]++;
    }
    clasificador_reg(base, CLASIFICADOR_ESTADO_OFS) = CLASIFICADOR_PON(CLASIFICADOR_ESTADO, CLASIFICADOR_ESTADO_TRAMA_MSK);
    return 0;
}
