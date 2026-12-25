#include <stdint.h>

#ifndef _BQUAD_DRIVER_H_
#define _BQUAD_DRIVER_H_

int bq_coef(uintptr_t base, double c) {
    int16_t coef = (int16_t)(c * 32768.0 + 0.5); // Redondeo a 16 fraccionarios
    if (coef > 32767) coef = 32767;             // Saturación superior
    if (coef < -32768) coef = -32768;           // Saturación inferior
    biquad_pon_b0_valor(base, BIQUAD_B0_RESET); // B0 es siempre 1, no se pone
    biquad_pon_b1_valor(base, (uint32_t)(coef << 16));
    return 0;
}

void bq_pon(uintptr_t base, const double b[3], const double a[3]) {
    biquad_pon_b0_valor(base, BIQUAD_B0_RESET);   // B0 es siempre 1
    biquad_pon_b1_valor(base, (uint32_t)(b[1] * 32768.0 + 0.5));
    biquad_pon_b2_valor(base, (uint32_t)(b[2] * 32768.0 + 0.5));
    biquad_pon_a1_valor(base, (uint32_t)(a[1] * 32768.0 + 0.5));
    biquad_pon_a2_valor(base, (uint32_t)(a[2] * 32768.0 + 0.5));
}

int bq_desbordado(uintptr_t base) {
    return BIQUAD_CAMPO(biquad_estado_desb(base), BIQUAD_ESTADO_DESB);
}

#endif
