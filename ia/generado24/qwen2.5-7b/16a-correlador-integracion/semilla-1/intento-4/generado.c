#include "correlador.h"

int corr_inicia(uintptr_t base)
{
    uint32_t id = CORRELADOR_REG(base, CORRELATOR_ID_OFS);
    
    if (id != CORRELATOR_ID_RESET) {
        return -1;
    }
    
    // Poner EN a 0 y luego a 1 para empezar un bloque de cero
    correlador_pon_ctrl_en(base, CORRELATOR_CTRL_EN_MSK << CORRELATOR_CTRL_EN_POS);
    uint32_t ctrl = CORRELADOR_REG(base, CORRELATOR_CTRL_OFS) | CORRELATOR_CTRL_IRQ_EN_MSK;
    correlador_pon_ctrl_irq_en(base, ctrl);

    // Borrar BLOQUE y DESB
    correlador_borra_estado_bloque(base);
    correlador_borra_estado_desb(base);

    return 0;
}

int corr_atiende(uintptr_t base)
{
    // Leer el estado
    uint32_t estado = CORRELADOR_REG(base, CORRELATOR_ESTADO_OFS);
    
    if (CORRELADOR_CAMPO(estado, CORRELATOR_ESTADO_BLOQUE_MSK)) {
        correlador_borra_estado_bloque(base);
        return 1;
    }
    
    if (CORRELADOR_CAMPO(estado, CORRELATOR_ESTADO_DESB_MSK)) {
        correlador_borra_estado_desb(base);
        return -1;
    }
    
    return 0;
}
