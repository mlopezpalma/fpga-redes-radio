#include "correlador.h"

int corr_inicia(uintptr_t base) {
    uint32_t ctrl = CORRELADOR_REG(base, CORRELADOR_CTRL_OFS);
    if (CORRELADOR_CAMPO(ctrl, CORRELADOR_CTRL_ID) != CORRELADOR_ID_RESET) {
        return -1; /* no es nuestro correlador */
    }
    ctrl &= ~CORRELADOR_PON(CORRELADOR_CTRL_EN_POS, 0);
    ctrl |= CORRELADOR_PON(CORRELADOR_CTRL_EN_POS, 1);
    CORRELADOR_REG(base, CORRELADOR_CTRL_OFS) = ctrl;
    uint32_t muestras = CORRELADOR_MUESTRAS_RESET;
    CORRELADOR_REG(base, CORRELADOR_MUESTRAS_OFS) = muestras;
    correlador_borra_estado_bloque(base);
    correlador_borra_estado_desb(base);
    return 0; /* todo OK */
}

int corr_atiende(uintptr_t base) {
    uint32_t ctrl = CORRELADOR_REG(base, CORRELADOR_CTRL_OFS);
    if (CORRELADOR_CAMPO(ctrl, CORRELADOR_CTRL_EN_POS)) {
        uint32_t muestras = CORRELADOR_MUESTRAS_VALOR_MSK & CORRELADOR_REG(base, CORRELADOR_MUESTRAS_OFS);
        if (muestras == 0) {
            /* bloque completo */
            return 1;
        } else {
            /* desborde */
            return -1;
        }
    } else {
        /* no es nuestro correlador o no está disponible */
        return 0;
    }
}
