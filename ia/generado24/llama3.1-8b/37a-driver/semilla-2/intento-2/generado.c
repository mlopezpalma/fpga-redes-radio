#include "hdl/37a-hamming/ip/sw/secded.h"

int secded_inicia(uintptr_t base) {
    if (secded_comprueba(base) == -1) return -1;

    SECDED_REG(base, SECDED_ESTADO_OFS) = 0x00000011; // Borra ESTADO
    SECDED_REG(base, SECDED_CTRL_OFS) |= SECDED_PON(SECDED_CTRL_IRQ_EN_POS, 1); // Pone CTRL.IRQ_EN a 1

    return 0;
}

void secded_atiende(uintptr_t base) {
    uint32_t estado = SECDED_REG(base, SECDED_ESTADO_OFS);
    volatile uint32_t *secded_simples_ptr = &secded_simples;
    volatile uint32_t *secded_dobles_ptr = &secded_dobles;
    volatile uint32_t *secded_desbordes_ptr = &secded_desbordes;

    if (SECDED_CAMPO(estado, SECDED_ESTADO_SIMPLE_POS)) {
        (*secded_simples_ptr)++;
    }
    if (SECDED_CAMPO(estado, SECDED_ESTADO_DOBLE_POS)) {
        (*secded_dobles_ptr)++;
        secded_ultimo_sindrome = SECDED_REG(base, SECDEC_SINDROME_OFS);
    }
    if (SECDED_CAMPO(estado, SECDED_ESTADO_DESB_PAL_POS)) {
        (*secded_desbordes_ptr)++;
    }

    // Borra exactamente los bits que ha leído a 1
    SECDED_REG(base, SECDED_ESTADO_OFS) = SECDED_PON(SECDED_ESTADO_SIMPLE_POS, 0)
                                     | SECDED_PON(SECDED_ESTADO_DOBLE_POS, 0)
                                     | SECDED_PON(SECDED_ESTADO_DESB_PAL_POS, 0);
}
