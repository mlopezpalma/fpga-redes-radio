#include "hdl/45b-fm/ip/sw/fm_discriminador.h"

int fm_inicia(uintptr_t base) {
    if (fm_discriminador_comprueba(base) == -1) {
        return -1;
    }
    uint32_t estado = FM_DISCRIMINADOR_REG(base, FM_DISCRIMINADOR_ESTADO_OFS);
    estado &= ~(FM_DISCRIMINATOR_PON(FM_DISCRIMINATOR_ESTADO_DESB_MSK, 0));
    FM_DISCRIMINADOR_REG(base, FM_DISCRIMINADOR_ESTADO_OFS) = estado;
    return 0;
}

int fm_perdidas(uintptr_t base) {
    uint32_t estado = FM_DISCRIMINADOR_REG(base, FM_DISCRIMINADOR_ESTADO_OFS);
    if (estado & FM_DISCRIMINATOR_PON(FM_DISCRIMINATOR_ESTADO_DESB_MSK, 1)) {
        fm_discriminador_borra_estado_desb(base);
        return 1;
    }
    return 0;
}
