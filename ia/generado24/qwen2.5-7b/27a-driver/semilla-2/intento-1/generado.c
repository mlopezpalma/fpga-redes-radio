#include "biquad.h"

// Cuantifica un coeficiente real a 18 bits con 16 fraccionarios (redondeo y saturación a [−2, 2)) y lo devuelve en complemento a 2 en los 18 bits bajos.
uint32_t bq_coef(double c) {
    // Rango de representación: -2.0 a 2.0
    if (c < -2.0) c = -2.0;
    else if (c > 2.0) c = 2.0;

    // Convertir a Q16.10 (18 bits con 16 fraccionarios)
    uint32_t valor = (uint32_t)(c * 1024.0);

    // Saturación
    if (valor > 0x3FFFFu) valor = 0x3FFFFu;
    else if (valor < -0x3FFFu) valor = -0x3FFFu;

    // Redondeo hacia cero y conversión a complemento a 2
    uint32_t result = ((valor + 1) >> 1) ^ 0x3FFFFu;
    return result;
}

// Escribe B0, B1, B2, A1 y A2 (a[0] es 1 y no se escribe)
void bq_pon(uintptr_t base, const double b[3], const double a[3]) {
    uint32_t b0 = bq_coef(b[0]);
    uint32_t b1 = bq_coef(b[1]);
    uint32_t b2 = bq_coef(b[2]);
    uint32_t a1 = bq_coef(a[1]);
    uint32_t a2 = bq_coef(a[2]);

    // Poner B0
    biquad_pon_b0_valor(base, b0);
    // Poner B1
    biquad_pon_b1_valor(base, b1);
    // Poner B2
    biquad_pon_b2_valor(base, b2);
    // Poner A1
    biquad_pon_a1_valor(base, a1);
    // Poner A2
    biquad_pon_a2_valor(base, a2);
}

// Comprueba antes el ID con biquad_comprueba()
int bq_desbordado(uintptr_t base) {
    return biquad_estado_desb(base);
}
