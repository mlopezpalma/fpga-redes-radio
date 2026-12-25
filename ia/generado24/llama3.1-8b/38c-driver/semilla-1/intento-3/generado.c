#include "hdl/38c-pwm/ip/sw/pwm_centrado.h"

int pwm_inicia(uintptr_t base, uint32_t per, uint32_t tm) {
    if (per < 2) {
        return -1;
    }
    
    int resultado = pwm_centrado_comprueba(base);
    if (resultado != 0) {
        return -1;
    }

    pwm_centrado_pon_per_valor(base, per);
    pwm_centrado_pon_tm_valor(base, tm);

    uint32_t ciclo = (per + tm) * per / (2 * tm);
    
    if (ciclo > PWM_CENTRADO_PER_VALOR_MSK) {
        ciclo = PWM_CENTRADO_PER_VALOR_MSK;
    } else if (ciclo == 0) {
        pwm_centrado_borra_estado_valle(base);
        return -1;
    }
    
    pwm_centrado_pon_ciclo_valor(base, ciclo);

    pwm_centrado_borra_estado_valle(base);

    pwm_centrado_pon_ctrl_en(base, 1);
    pwm_centrado_pon_ctrl_irq_en(base, 1);

    return 0;
}

void pwm_valle(uintptr_t base, int32_t u, int32_t umax) {
    if (u < -umax || u > umax) {
        pwm_centrado_borra_estado_valle(base);
        return;
    }

    uint32_t ciclo = ((u + umax) * PWM_CENTRADO_PER_VALOR_MSK / (2 * umax)) & 
                     PWM_CENTRADO_PER_VALOR_MSK;

    pwm_centrado_pon_per_valor(base, ciclo);

    pwm_centrado_borra_estado_valle(base);
}
