#include <stdint.h>
#include "pwm.h"

int pwm_arranca(uintptr_t base, uint32_t f_clk, uint32_t f_pwm) {
    if (pwm_comprueba(base) != PWM_ID_RESET) return -1;

    // Calcular PRESC para PERIODO 16 bits
    uint32_t presc = f_clk / (4 * f_pwm) - 1;
    pwm_pon_ctrl_presc(base, presc);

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
    if (canal < 0 || canal > 3) return;

    // Convertir milésimas a valor para CMP
    uint32_t cmp_val = (milesimas / 1000.0 * 65535 + 0.5); // Redondeo

    switch (canal) {
        case 0: pwm_pon_cmp0_valor(base, cmp_val); break;
        case 1: pwm_pon_cmp1_valor(base, cmp_val); break;
        case 2: pwm_pon_cmp2_valor(base, cmp_val); break;
        case 3: pwm_pon_cmp3_valor(base, cmp_val); break;
    }
}

int pwm_fin(uintptr_t base) {
    uint32_t fin = PWM_REG(base, PWM_ESTADO_OFS) & PWM_ESTADO_FIN_MSK;
    pwm_borra_estado_fin(base);
    return fin;
}
