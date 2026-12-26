#include <stdint.h>

volatile uint32_t secded_simples, secded_dobles, secded_desbordes;

void secded_atiende(uintptr_t base) {
    uint32_t estado = SECDED_REG(base, SECDED_ESTADO_OFS);
    if (estado & SECDED_ESTADO_SIMPLE_MSK)
        secded_simples++;
    SECDED_BORRA_ESTADO_SIMPLE(base);

    if (estado & SECDED_ESTADO_DOBLE_MSK) {
        secded_dobles++;
        uint32_t sindrome = SECDED_REG(base, SECDED_SINDROME_OFS);
        secded_ultimo_sindrome = sindrome;
    }
    SECDED_BORRA_ESTADO_DOBLE(base);

    if (estado & SECDED_ESTADO_DESB_PAL_MSK)
        secded_desbordes++;
    SECDED_BORRA_ESTADO_DESB_DEC(base);
}

int secded_inicia(uintptr_t base) {
    uint32_t ctrl = secded_ctrl_irq_en(base);
    if (secded_comprueba(base) == -1)
        return -1;

    SECDED_PON(SECDED_ESTADO_SIMPLE_MSK | SECDED_ESTADO_DOBLE_MSK |
               SECDED_ESTADO_DESB_PAL_MSK, 1)(base, 0);
    secded_pon_ctrl_irq_en(base, ctrl | 1);

    return 0;
}
