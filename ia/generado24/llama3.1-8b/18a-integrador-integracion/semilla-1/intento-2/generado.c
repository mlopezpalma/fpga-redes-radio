#include "integrador.h"
#include <stdint.h>

int integ_inicia(uintptr_t base, int restar) {
    uint32_t id = INTEGRADOR_REG(base, INTEGRADOR_ID_OFS);
    if (id != INTEGRADOR_ID_RESET) {
        return -1;
    }
    
    uint32_t ctrl = INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS);
    ctrl &= ~INTEGRADOR_PON(INTEGRADOR_CTRL_EN_POS, 1u);
    ctrl |= INTEGRADOR_PON(INTEGRADOR_CTRL_RESTA_POS, restar);
    ctrl |= INTEGRADOR_PON(INTEGRADOR_CTRL_IRQ_EN_POS, 1u);
    
    INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS) = ctrl;
    
    integrador_borra_estado_saturo(base);
    
    return 0;
}

int32_t integ_lee(uintptr_t base) {
    uint32_t acum = INTEGRADOR_REG(base, INTEGRADOR_ACUM_OFS);
    return (acum >> (INTEGRADOR_ACUM_VALOR_POS + 20)) ^ ((1u << 31) - 1);
}

int integrador_saturo(uintptr_t base) {
    uint32_t sat = INTEGRADOR_CAMPO(INTEGRADOR_REG(base, INTEGRADOR_ESTADO_OFS), INTEGRADOR_ESTADO_SATURO_POS);
    integrador_borra_estado_saturo(base);
    return sat;
}
