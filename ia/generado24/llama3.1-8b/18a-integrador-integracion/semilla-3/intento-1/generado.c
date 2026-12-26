#include "integrador.h"

int integ_inicia(uintptr_t base, int restar) {
    /* Comprueba el ID */
    if (INTEGRADOR_ID_OFS != INTEGRADOR_REG(base, INTEGRADOR_ID_OFS)) {
        return -1;
    }
    
    /* Borra el acumulador (EN a 0 y a 1) */
    INTEGRADOR_PON(INTEGRADOR_CTRL_EN_POS, 0);
    
    /* Fija RESTA */
    INTEGRADOR_pon_ctrl_resta(base, restar ? INTEGRADOR_PON(INTEGRADOR_CTRL_RESTA_POS, 1) : 0);
    
    /* Borra SATURO */
    integrador_borra_estado_saturo(base);
    
    /* Habilita la interrupción */
    INTEGRADOR_PON(INTEGRADOR_CTRL_IRQ_EN_POS, 1);
    
    return 0;
}

int32_t integ_lee(uintptr_t base) {
    uint32_t acum = INTEGRADOR_REG(base, INTEGRADOR_ACUM_OFS);
    return (acum >> INTEGRADOR_ACUM_VALOR_POS) << INTEGRADOR_ACUM_VALOR_POS;
}

int integ_saturo(uintptr_t base) {
    int saturo = INTEGRADOR_CAMPO(INTEGRADOR_estado_sat(base), INTEGRADOR_ESTADO_SATURO_POS);
    integrador_borra_estado_saturo(base);
    return saturo;
}
