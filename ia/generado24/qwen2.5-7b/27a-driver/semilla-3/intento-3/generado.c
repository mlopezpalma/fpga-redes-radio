#include "biquad.h"

int biquad_comprueba(uintptr_t base) {
    return BIQUAD_ID_RESET == BIQUAD_REG(base, BIQUAD_ID_OFS);
}

uint32_t bq_coef(double c) {
    int16_t valor = (int16_t)(c * 32768.0f + 0.5f); // Redondeo
    if (valor < -32768) valor = -32768;           // Saturación inferior
    if (valor > 32767) valor = 32767;             // Saturación superior
    return (uint32_t)(valor & 0x3FFFFu);          // Mantener 18 bits
}

void bq_pon(uintptr_t base, const double b[3], const double a[3]) {
    uint32_t valor_b0 = (uint32_t)((b[0] * 32768.0f + 0.5f) & 0x3FFFFu);
    uint32_t valor_b1 = (uint32_t)((b[1] * 32768.0f + 0.5f) & 0x3FFFFu);
    uint32_t valor_b2 = (uint32_t)((b[2] * 32768.0f + 0.5f) & 0x3FFFFu);
    uint32_t valor_a1 = (uint32_t)(((a[1] * 32768.0f - 32768.0f + 0.5f) & 0x3FFFFu));
    uint32_t valor_a2 = (uint32_t)(((a[2] * 32768.0f - 32768.0f + 0.5f) & 0x3FFFFu));

    biquad_pon_b0_valor(base, valor_b0);
    biquad_pon_b1_valor(base, valor_b1);
    biquad_pon_b2_valor(base, valor_b2);
    biquad_pon_a1_valor(base, valor_a1);
    biquad_pon_a2_valor(base, valor_a2);
}

int bq_desbordado(uintptr_t base) {
    return BIQUAD_REG(base, BIQUAD_ESTADO_OFS) & BIQUAD_ESTADO_DESB_MSK;
}
