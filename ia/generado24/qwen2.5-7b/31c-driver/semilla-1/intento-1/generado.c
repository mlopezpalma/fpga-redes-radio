#include <stdint.h>
#include "clasificador.h"

static void cl_borra_estado(uintptr_t base) {
    clasificador_borra_estado_trama(base);
    clasificador_borra_estado_desb(base);
}

int cl_inicia(uintptr_t base) {
    uint32_t id = CLASIFICADOR_REG(base, CLASIFICADOR_ID_OFS);
    if (id != CLASIFICADOR_ID_RESET) return -1;
    clasificador_pon_ctrl_irq_en(base, 1);
    cl_borra_estado(base);
    return 0;
}

void cl_irq(uintptr_t base, uint32_t *cuenta, uint32_t clase) {
    uint32_t estado = clasificador_estado_trama(base);
    if (estado & CLASIFICADOR_ESTADO_DESB_MSK) {
        clasificador_borra_estado_desb(base);
        return;
    }
    clasificador_borra_estado_trama(base);
    *cuenta |= 1 << clase;
}
