#include <stdint.h>

int integ_inicia(uintptr_t base, int restar) {
    // Comprueba el ID
    if (INTEGRADOR_REG(base, INTEGRADOR_ID_OFS) != INTEGRADOR_ID_RESET)
        return -1;

    // Borra el acumulador
    while (!(INTEGRADOR_CAMPO(INTEGRADOR_REG(base, INTEGRADOR_ESTADO_OFS), INTEGRADOR_ESTADO_SAT)));
    
    // Fija RESTA si se indica
    if (restar) {
        uint32_t ctrl = INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS);
        INTEGRADOR_PON(INTEGRADOR_CTRL_RESTA_MSK, 1);
        INTEGRADOR_pon_ctrl_en(base, ctrl | INTEGRADOR_CTRL_RESTA_MSK);
    }

    // Borra SATURO
    integrador_borra_estado_saturo(base);

    // Habilita la interrupción
    uint32_t ctrl = INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS);
    INTEGRADOR_PON(INTEGRADOR_CTRL_IRQ_EN_MSK, 1);
    INTEGRADOR_pon_ctrl_en(base, ctrl | INTEGRADOR_CTRL_IRQ_EN_MSK);

    return 0;
}

int32_t integ_lee(uintptr_t base) {
    int32_t valor = INTEGRADOR_REG(base, INTEGRADOR_ACUM_OFS);
    if (valor & (1 << 19))
        valor -= (1 << 20); // Extendemos el signo a 32 bits
    return valor;
}

int integ_saturo(uintptr_t base) {
    uint32_t saturo = INTEGRADOR_REG(base, INTEGRADOR_ESTADO_OFS);
    if ((saturo & INTEGRADOR_ESTADO_SATURO_MSK) != 0)
        integrador_borra_estado_saturo(base);
    return (saturo & INTEGRADOR_ESTADO_SAT_POS) != 0;
}
