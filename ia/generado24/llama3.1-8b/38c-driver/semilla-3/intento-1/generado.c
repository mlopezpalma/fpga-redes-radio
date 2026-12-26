#include "hdl/38c-pwm/ip/sw/pwm_centrado.h"

int pwm_inicia(uintptr_t base, uint32_t per, uint32_t tm) {
    if (per < 2) {
        return -1;
    }
    
    int resultado = pwm_centrado_comprueba(base);
    if (resultado == -1) {
        return -1;
    }
    
    // Escribir PER y TM
    pwm_centrado_pon_per_valor(base, per);
    pwm_centrado_pon_tm_valor(base, tm);
    
    // Poner CICLO a 0 y borra VALLE
    pwm_centrado_borra_estado_valle(base);
    pwm_centrado_pon_ciclo_valor(base, 0);
    
    // Poner IRQ_EN y EN a 1
    pwm_centrado_pon_ctrl_irq_en(base, 1);
    pwm_centrado_pon_ctrl_en(base, 1);
    
    return 0;
}

void pwm_valle(uintptr_t base, int32_t u, int32_t umax) {
    uint32_t ciclo = (u + umax) * PWM_CENTRADO_PER_RESET / (2 * umax);
    ciclo = (ciclo < PWM_CENTRADO_PER_VALOR_MSK) ? ciclo : PWM_CENTRADO_PER_VALOR_MSK;
    ciclo = (ciclo > 0) ? ciclo : 0;
    
    pwm_centrado_pon_per_valor(base, ciclo);
    pwm_centrado_borra_estado_valle(base);
}
