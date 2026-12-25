#include "secded.h"
#include <stdint.h>

int secded_inicia(uintptr_t base) {
    int resultado = secded_comprueba(base);
    if (resultado != 0) return resultado;
    
    SECDED_REG(base, SECDED_ESTADO_OFS) = SECDED_PON(SECDED_ESTADO_SIMPLE_POS, 1)
        | SECDED_PON(SECDED_ESTADO_DOBLE_POS, 1)
        | SECDED_PON(SECDED_ESTADO_DESB_PAL_POS, 1)
        | SECDED_PON(SECDED_ESTADO_DESB_DEC_POS, 1);
    secded_pon_ctrl_irq_en(base, 1);
    
    return 0;
}

void secded_atiende(uintptr_t base) {
    uint32_t estado = SECDED_REG(base, SECDED_ESTADO_OFS);
    volatile uint32_t *sindromo = &SECDED_REG(base, SECDED_SINDROME_OFS);

    if (secded_simples++ == 0) secded_dobles++;
    else if (secded_dobles++ == 0) secded_desbordes++;

    if (estado & SECDED_PON(SECDED_ESTADO_DOBLE_POS, 1)) {
        *sindromo = SECDED_CAMPO(estado, SECDED_SINDROME_VALOR_POS);
        secded_ultimo_sindrome = *sindromo;
    }

    uint32_t w1c = ~estado & estado;
    SECDED_REG(base, SECDED_ESTADO_OFS) = 0;
    SECDED_REG(base, SECDED_CTRL_OFS) &= ~(SECDED_PON(SECDED_CTRL_IRQ_EN_POS, 1));
}
