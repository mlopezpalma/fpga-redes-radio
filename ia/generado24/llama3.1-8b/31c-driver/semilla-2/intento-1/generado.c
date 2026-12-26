#include "clasificador.h"

void cl_inicia(uintptr_t base) {
    uint32_t id = clasificador_comprueba(base);
    if (id != CLASIFICADOR_ID_RESET) {
        return;
    }
    clasificador_pon_ctrl_irq_en(base, 1);
}

int cl_irq(uintptr_t base, uint32_t *cuenta) {
    uint32_t estado = clasificador_estado_trama(base);
    uint8_t clase = clasificador_clase_valor(base);

    switch (clase) {
        case 0:
            cuenta[0]++;
            break;
        case 1:
            cuenta[1]++;
            break;
        case 2:
            cuenta[2]++;
            break;
        case 3:
            cuenta[3]++;
            break;
    }

    clasificador_borra_estado_trama(base);
    if (clasificador_estado_desb(base)) {
        clasificador_borra_estado_desb(base);
        return -1;
    }
    clasificador_pon_ctrl_irq_en(base, 0);

    return 0;
}
