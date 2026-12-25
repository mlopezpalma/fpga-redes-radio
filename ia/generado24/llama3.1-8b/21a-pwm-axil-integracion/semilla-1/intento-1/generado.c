#include "pwm.h"

int pwm_arranca(uintptr_t base, uint32_t f_clk, uint32_t f_pwm) {
    if (PWM_comprueba(base) == -1) {
        return -1; // no hay un PWM de esta versión en la base
    }

    uint32_t presc = 0;
    while ((presc << PWM_CTRL_PRESC_POS) > f_clk / f_pwm) {
        presc <<= 1;
    }
    pwm_pon_ctrl_presc(base, presc);

    for (int i = 0; i < 4; i++) {
        pwm_pon_cmp(i, 0);
    }

    pwm_borra_estado_fin(base);

    return 0;
}

void pwm_ciclo(uintptr_t base, int canal, uint32_t milesimas) {
    if (milesimas > 1000 || milesimas < 0) {
        // error: milesimas fuera de rango
        return;
    }

    uint32_t cmp = (uint32_t)((f_pwm * milesimas / 1000.0) + 0.5);
    pwm_pon_cmp(canal, cmp);
}

int pwm_fin(uintptr_t base) {
    uint32_t fin = pwm_estado_fin(base);
    pwm_borra_estado_fin(base);
    return fin;
}
