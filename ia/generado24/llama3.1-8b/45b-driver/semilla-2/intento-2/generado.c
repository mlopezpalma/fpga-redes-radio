#include "hdl/45b-fm/ip/sw/fm_discriminador.h"

int fm_inicia(uintptr_t base) {
    if (fm_discriminador_comprueba(base) == -1) {
        return -1;
    }
    uint32_t estado_desb = FM_DISCRIMINADOR_CAMPO(fm_discriminador_estado_desb(base), FM_DISCRIMINATOR_ESTADO_DESB);
    return 0;
}

int fm_perdidas(uintptr_t base) {
    uint32_t desb = fm_discriminador_estado_desb(base);
    if (desb == 1) {
        fm_discriminador_borra_estado_desb(base);
        return 1;
    }
    return 0;
}
