#include <stdint.h>
#include "fm_discriminador.h"

int fm_inicia(uintptr_t base) {
    if (fm_discriminador_comprueba(base) == -1) {
        return -1;
    }
    fm_discriminador_borra_estado_desb(base);
    return 0;
}

int fm_perdidas(uintptr_t base) {
    uint32_t desb = FM_DISCRIMINADOR_REG(base, FM_DISCRIMINADOR_ESTADO_OFS + FM_DISCRIMINADOR_ESTADO_DESB_MSK);
    if (desb == 1) {
        FM_DISCRIMINADOR_REG(base, FM_DISCRIMINADOR_ESTADO_OFS) &= ~FM_DISCRIMINADOR_ESTADO_DESB_MSK;
        return 1;
    }
    return 0;
}
