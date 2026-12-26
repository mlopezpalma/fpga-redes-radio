#include "sw/biquad.h"

int biquad_comprueba(uintptr_t base) {
    return BIQUAD_ID == BIQUAD_REG(base, BIQUAD_ID_OFS);
}

uint32_t biquad_ctrl_modo(uintptr_t base) {
    return (BIQUAD_REG(base, BIQUAD_CTRL_OFS) >> BIQUAD_CTRL_MODO_POS) & BIQUAD_CTRL_MODO_MSK;
}

void biquad_pon_ctrl_modo(uintptr_t base, uint32_t v) {
    BIQUAD_REG(base, BIQUAD_CTRL_OFS) = (BIQUAD_PON(BIQUAD_CTRL_MODO, v) | BIQUAD_CTRL_RESET);
}

uint32_t biquad_ctrl_re(uintptr_t base) {
    return (BIQUAD_REG(base, BIQUAD_CTRL_OFS) >> BIQUAD_CTRL_RE_POS) & BIQUAD_CTRL_RE_MSK;
}

void biquad_pon_ctrl_re(uintptr_t base, uint32_t v) {
    BIQUAD_REG(base, BIQUAD_CTRL_OFS) = (BIQUAD_PON(BIQUAD_CTRL_RE, v) | BIQUAD_CTRL_RESET);
}

uint32_t biquad_ctrl_sat(uintptr_t base) {
    return (BIQUAD_REG(base, BIQUAD_CTRL_OFS) >> BIQUAD_CTRL_SAT_POS) & BIQUAD_CTRL_SAT_MSK;
}

void biquad_pon_ctrl_sat(uintptr_t base, uint32_t v) {
    BIQUAD_REG(base, BIQUAD_CTRL_OFS) = (BIQUAD_PON(BIQUAD_CTRL_SAT, v) | BIQUAD_CTRL_RESET);
}

uint32_t biquad_ctrl_irq_en(uintptr_t base) {
    return (BIQUAD_REG(base, BIQUAD_CTRL_OFS) >> BIQUAD_CTRL_IRQ_EN_POS) & BIQUAD_CTRL_IRQ_EN_MSK;
}

void biquad_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    BIQUAD_REG(base, BIQUAD_CTRL_OFS) = (BIQUAD_PON(BIQUAD_CTRL_IRQ_EN, v) | BIQUAD_CTRL_RESET);
}

uint32_t biquad_estado_desb(uintptr_t base) {
    return (BIQUAD_REG(base, BIQUAD_ESTADO_OFS) >> BIQUAD_ESTADO_DESB_POS) & BIQUAD_ESTADO_DESB_MSK;
}

void biquad_borra_estado_desb(uintptr_t base) {
    uint32_t estado = BIQUAD_REG(base, BIQUAD_ESTADO_OFS);
    if (estado & 1) { // BIQUAD_ESTADO_DESB_MSK
        BIQUAD_REG(base, BIQUAD_ESTADO_OFS) = 0;
    }
}

double bq_coef(double c) {
    int i;
    uint32_t valor;
    for (i = 0; i < 18; i++) {
        valor = (uint32_t)((c * 65536.0 + 32768.0));
        if (valor > 2.0 * 65536 || valor < -2.0 * 65536) {
            valor = (valor > 0 ? 2 : -2);
        }
        c -= valor / 65536.0;
    }
    return (double)(valor & BIQUAD_B0_VALOR_MSK) / 65536.0;
}

void bq_pon(uintptr_t base, const double b[3], const double a[3]) {
    uint32_t valor;

    valor = (uint32_t)bq_coef(a[1]);
    biquad_pon_b2_valor(base, valor);

    valor = (uint32_t)bq_coef(b[0] + b[1] * 65536.0);
    biquad_pon_b0_valor(base, valor);

    valor = (uint32_t)bq_coef(b[1]);
    biquad_pon_b1_valor(base, valor);

    valor = -(uint32_t)bq_coef(a[2] + a[1] * 65536.0);
    biquad_pon_a2_valor(base, valor);

    valor = (uint32_t)bq_coef(a[1]);
    biquad_pon_a1_valor(base, valor);
}
