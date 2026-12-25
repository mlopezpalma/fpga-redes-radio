#include "pwm.h"

int pwm_arranca(uintptr_t base, uint32_t f_clk, uint32_t f_pwm) {
    // Comprueba el ID
    if (PWM_REG(base, PWM_ID_OFS) != PWM_ID_RESET) return -1;

    // Elegir el menor PRESC que deja PERIODO en 16 bits para esa frecuencia
    uint32_t presc = 0;
    for (presc = PWM_CTRL_PRESC_MSK; presc > 0; presc >>= 1) {
        if ((f_clk / presc) >= f_pwm) break;
    }

    // Poner los cuatro CMP a 0
    pwm_pon_cmp0_valor(base, 0);
    pwm_pon_cmp1_valor(base, 0);
    pwm_pon_cmp2_valor(base, 0);
    pwm_pon_cmp3_valor(base, 0);

    // Borrar FIN y arrancar
    pwm_borra_estado_fin(base);
    pwm_pon_ctrl_en(base, 1);

    return 0;
}

void pwm_ciclo(uintptr_t base, int canal, uint32_t milesimas) {
    if (canal < 0 || canal > 3) return; // Comprobar el canal
    uint32_t valor = (milesimas * PWM_PERIODO_RESET / 1000);

    pwm_pon_cmp0_valor(base, valor);
}

int pwm_fin(uintptr_t base) {
    uint32_t fin = PWM_REG(base, PWM_ESTADO_OFS) & PWM_ESTADO_FIN_MSK;
    pwm_borra_estado_fin(base);
    return fin;
}
