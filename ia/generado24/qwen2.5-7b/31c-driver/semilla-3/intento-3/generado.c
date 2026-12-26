#include <stdint.h>
#include "clasificador.h"

int cl_inicia(uintptr_t base) {
    uint32_t id = CLASIFICADOR_REG(base, CLASIFICADOR_ID_OFS);
    if (id != CLASIFICADOR_ID_RESET) return -1;
    clasificador_pon_ctrl_irq_en(base, 1);
    return 0;
}

int cl_irq(uintptr_t base, int *cuenta) {
    uint32_t estado = clasificador_estado_trama(base);
    if (!estado) return -1; // No hay trama
    *cuenta += CLASIFICADOR_CAMPO(clasificador_clase_valor(base), CLASIFICADOR_CLASE_VALOR_POS) & 0x3;
    clasificador_borra_estado_trama(base);
    clasificador_borra_estado_desb(base);
    return -1;
}
