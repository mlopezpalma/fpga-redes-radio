#include "secded.h"

int secded_inicia(uintptr_t base) {
    if (secded_comprueba(base) == -1) {
        return -1;
    }
    
    SECDED_REG(base, SECDED_CTRL_OFS) |= 1 << SECDED_CTRL_IRQ_EN_POS;
    
    return 0;
}

void secded_atiende(uintptr_t base) {
    uint32_t estado = SECDED_REG(base, SECDED_ESTADO_OFS);
    (*secded_simples)++;
    if (estado & SECDED_ESTADO_DOBLE_MSK) {
        (*secded_dobles)++;
        SECDED_REG(base, SECDED_SINDROME_OFS) = estado;
    }
    if (estado & SECDED_ESTADO_DESB_PAL_MSK) {
        (*secded_desbordes)++;
    }
    
    // Borra exactamente los bits que estaban a 1
    SECDED_REG(base, SECDED_ESTADO_OFS) = ~estado & (0x00000011 << SECDED_ESTADO_SIMPLE_POS);
}
