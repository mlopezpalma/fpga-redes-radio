#include "pwm_centrado.h"

int pwm_inicia(uintptr_t base, uint32_t per, uint32_t tm) {
    if (pwm_centrado_comprueba(base) == -1 || per < 2) return -1;
    
    pwm_centrado_pon_per_valor(base, per);
    pwm_centrado_pon_tm_valor(base, tm);
    pwm_centrado_pon_ciclo_valor(base, 0);
    pwm_centrado_borra_estado_valle(base);
    pwm_centrado_pon_ctrl_en(base, 1);
    pwm_centrado_pon_ctrl_irq_en(base, 1);

    return 0;
}

void pwm_valle(uintptr_t base, int32_t u, int32_t umax) {
    uint32_t ciclo = (uint32_t)(((int64_t)u + umax) * PWM_CENTRADO_PER_VALOR_POS / ((int64_t)(2 * umax)));
    if (ciclo > PWM_CENTRADO_PER_VALOR_MSK) ciclo = PWM_CENTRADO_PER_VALOR_MSK;
    pwm_centrado_pon_ciclo_valor(base, ciclo);
    pwm_centrado_borra_estado_valle(base);
}
