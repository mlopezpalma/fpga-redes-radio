#include "hdl/45b-fm/ip/sw/fm_discriminador.h"

int fm_inicia(uintptr_t base) {
    if (fm_discriminador_comprueba(base) == -1) {
        return -1;
    }
    
    FM_DISCRIMINADOR_REG(base, FM_DISCRIMINADOR_ESTADO_OFS) &= ~FM_DISCRIMINADOR_PON(FM_DISCRIMINADOR_ESTADO_DESB_MSK, 0);
    return 0;
}

int fm_perdidas(uintptr_t base) {
    uint32_t estado_desb = fm_discriminador_estado_desb(base);
    
    if (estado_desb == 1) {
        FM_DISCRIMINADOR_REG(base, FM_DISCRIMINADOR_ESTADO_OFS) &= ~FM_DISCRIMINADOR_PON(FM_DISCRIMINADOR_ESTADO_DESB_MSK, 0);
        return 1;
    } else {
        return 0;
    }
}
