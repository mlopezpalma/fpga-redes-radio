#include "secded.h"

int secded_inicia(uintptr_t base) {
    if (secded_comprueba(base) == -1) {
        return -1;
    }
    
    SECDED_REG(base, SECDED_ESTADO_OFS) = 0x00000011; // Borra todos los bits
    SECDED_REG(base, SECDED_CTRL_OFS) |= SECDED_PON(SECDED_CTRL_IRQ_EN_POS, 1);
    
    return 0;
}

void secded_atiende(uintptr_t base) {
    uint32_t estado = SECDED_REG(base, SECDED_ESTADO_OFS);
    volatile uint32_t *secded_simples = &secded_simples;
    volatile uint32_t *secded_dobles = &secded_dobles;
    volatile uint32_t *secded_desbordes = &secded_desbordes;
    
    // Lee el estado una sola vez
    SECDED_REG(base, SECDED_ESTADO_OFS) = 0x00000000;
    
    // Suma 1 a los contadores según los bits que estaban a 1
    if (SECDED_CAMPO(estado, SECDED_ESTADO_SIMPLE_POS)) {
        (*secded_simples)++;
    }
    if (SECDED_CAMPO(estado, SECDED_ESTADO_DOBLE_POS)) {
        (*secded_dobles)++;
    }
    if (SECDED_CAMPO(estado, SECDED_ESTADO_DESB_PAL_POS)) {
        (*secded_desbordes)++;
    }
    
    // Guarda el síndrome en secded_ultimo_sindrome si DOBLE estaba a 1
    if (SECDED_CAMPO(estado, SECDED_ESTADO_DOBLE_POS)) {
        SECDED_REG(base, SECDED_SINDROME_OFS) = estado;
    }
    
    // Borra exactamente los bits que estaban a 1
    SECDED_REG(base, SECDED_ESTADO_OFS) = ~estado & (0x00000011 << SECDED_ESTADO_SIMPLE_POS);
}
