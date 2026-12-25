#include "fm_discriminador.h"

int fm_inicia(uintptr_t base) {
    if (fm_discriminador_comprueba(base) != FM_DISCRIMINADOR_ID_RESET) {
        return -1;
    }
    fm_discriminador_borra_estado_desb(base);
    return 0;
}

int fm_perdidas(uintptr_t base) {
    uint32_t desb = fm_discriminador_estado_desb(base);
    if (desb & FM_DISCRIMINADOR_ESTADO_DESB_MSK) {
        fm_discriminador_borra_estado_desb(base);
        return 1;
    }
    return 0;
}
