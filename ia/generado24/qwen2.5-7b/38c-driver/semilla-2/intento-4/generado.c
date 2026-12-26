#include <stdint.h>

int pwm_inicia(uintptr_t base, uint32_t per, uint32_t tm) {
    if (per < 2 || pwm_centrado_comprueba(base) == -1) {
        return -1;
    }
    pwm_centrado_pon_per_valor(base, per);
    pwm_centrado_pon_tm_valor(base, tm);
    pwm_centrado_pon_ciclo_valor(base, 0);
    pwm_centrado_borra_estado_valle(base);
    pwm_centrado_pon_ctrl_en(base, 1);
    pwm_centrado_pon_ctrl_irq_en(base, 1);
    return 0;
}

void pwm_valle(uintptr_t base, int32_t u, int32_t umax) {
    uint32_t per = PWM_CENTRADO_REG(base, PWM_CENTRADO_PER_OFS);
    if (per < 2) return; // No debería ocurrir si se ha inicializado correctamente
    uint32_t ciclo = ((u + umax) * per) / (2 * umax);
    ciclo = (ciclo > per) ? per : ciclo;
    PWM_CENTRADO_REG(base, PWM_CENTRADO_CICLO_OFS) = ciclo;
    pwm_centrado_borra_estado_valle(base);
}
