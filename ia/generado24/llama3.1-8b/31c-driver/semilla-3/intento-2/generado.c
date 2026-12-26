#include "clasificador.h"

void cl_inicia(uintptr_t base) {
    if (clasificador_comprueba(base)) {
        clasificador_pon_ctrl_irq_en(base, 1);
        clasificador_borra_estado_trama(base);
        clasificador_borra_estado_desb(base);
    }
}

int clasificador_comprueba(uintptr_t base) {
    uint32_t id = CLASIFICADOR_REG(base, CLASIFICADOR_ID_OFS);
    return (id == CLASIFICADOR_ID_RESET);
}

int cl_irq(uintptr_t base, int *cuenta) {
    uint32_t estado = CLASIFICADOR_REG(base, CLASIFICADOR_ESTADO_OFS);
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
        default:
            // error, clase desconocida
            break;
    }

    CLASIFICADOR_REG(base, CLASIFICADOR_ESTADO_OFS) = 1; // borrar trama

    if (CLASIFICADOR_CAMPO(estado, CLASIFICADOR_ESTADO_DESB)) {
        clasificador_borra_estado_desb(base);
        return -1;
    }
    return 0;
}
