#include <stdint.h>
#include "sw/biquad.h"

int bq_comprueba(uintptr_t base) {
    return biquad_comprueba(base);
}

uint32_t bq_coef(double c) {
    int i;
    uint32_t v = 0;

    for (i = 16; i >= 0; i--) {
        if ((c * 2.0) > 1.0)
            v |= (1 << i);
        c -= (int)(c + 0.5);
    }

    return v;
}

void bq_pon(uintptr_t base, const double b[3], const double a[3]) {
    uint32_t ctrl = biquad_ctrl_modo(base);

    if ((ctrl & BIQUAD_CTRL_MODO_MSK) == BIQUAD_CTRL_MODO_POS)
        biquad_pon_b0_valor(base, bq_coef(b[0]));
    else
        biquad_pon_b1_valor(base, bq_coef(b[1]));

    biquad_pon_b2_valor(base, bq_coef(b[2]));
    biquad_pon_a1_valor(base, -bq_coef(a[1]));
    biquad_pon_a2_valor(base, -bq_coef(a[2]));
}

int bq_desbordado(uintptr_t base) {
    int desb = 0;

    if (biquad_estado_desb(base)) {
        desb = 1;
        biquad_borra_estado_desb(base);
    }

    return desb;
}
