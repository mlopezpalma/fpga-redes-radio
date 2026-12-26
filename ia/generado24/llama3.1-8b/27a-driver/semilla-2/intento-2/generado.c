#include "sw/biquad.h"

int bq_coef(double c) {
    int16_t valor = (int16_t)(c * 65536.0);
    if (valor < -32768 || valor > 32767)
        return 0;
    return valor;
}

void bq_pon(uintptr_t base, const double b[3], const double a[3]) {
    uint32_t ctrl = biquad_ctrl_modo(base);
    uint32_t estado = biquad_estado_desb(base);

    biquad_borra_estado_desb(base);

    uint16_t valor;

    /* B0 */
    valor = bq_coef(b[0]);
    if (valor != 0) {
        biquad_pon_b0_valor(base, BIQUAD_PON(BIQUAD_B0_VALOR, valor));
    }

    /* B1 */
    valor = bq_coef(b[1]);
    if (valor != 0) {
        biquad_pon_b1_valor(base, BIQUAD_PON(BIQUAD_B1_VALOR, valor));
    }

    /* B2 */
    valor = bq_coef(b[2]);
    if (valor != 0) {
        biquad_pon_b2_valor(base, BIQUAD_PON(BIQUAD_B2_VALOR, valor));
    }

    /* A1 */
    valor = -bq_coef(a[0] + a[1]);
    if (valor != 0) {
        biquad_pon_a1_valor(base, BIQUAD_PON(BIQUAD_A1_VALOR, valor));
    }

    /* A2 */
    valor = -bq_coef(a[1] + a[2]);
    if (valor != 0) {
        biquad_pon_a2_valor(base, BIQUAD_PON(BIQUAD_A2_VALOR, valor));
    }
}

int bq_desbordado(uintptr_t base) {
    int resultado = 0;
    uint32_t estado = biquad_estado_desb(base);
    if (estado != 0)
        resultado = 1;

    biquad_borra_estado_desb(base);

    return resultado;
}
