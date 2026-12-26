#include <stdint.h>
#include "integrador.h"

int integ_inicia(uintptr_t base, int restar) {
    uint32_t id = INTEGRADOR_REG(base, INTEGRADOR_ID_OFS);
    
    if (id != INTEGRADOR_ID_RESET) {
        return -1;
    }
    
    // Borra el acumulador
    integrador_pon_ctrl_en(base, 0);
    integrador_pon_ctrl_resta(base, restar ? 1 : 0);
    integrador_pon_ctrl_irq_en(base, 1);

    return 0;
}

int32_t integ_lee(uintptr_t base) {
    uint32_t valor = INTEGRADOR_REG(base, INTEGRADOR_ACUM_OFS);
    
    if (valor & INTEGRADOR_ESTADO_SAT_MSK) {
        return ((int32_t)(~(INTEGRADOR_ACUM_VALOR_MSK - 1)) & 0xFFFFF800u) | (valor & 0x000FFFFFu);
    }
    
    return (int32_t)(INTEGRADOR_ACUM_VALOR_MSK & valor);
}

int integ_saturo(uintptr_t base) {
    uint32_t saturo = INTEGRADOR_REG(base, INTEGRADOR_ESTADO_OFS) & INTEGRADOR_ESTADO_SATURO_MSK;
    
    if (saturo) {
        integrador_pon_ctrl_en(base, 1);
        saturo &= INTEGRADOR_ESTADO_SATURO_MSK;
    }
    
    return saturo;
}
