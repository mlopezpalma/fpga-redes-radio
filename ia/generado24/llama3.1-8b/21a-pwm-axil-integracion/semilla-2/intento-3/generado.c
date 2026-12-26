#include "pwm.h"

int pwm_arranca(uintptr_t base, uint32_t f_clk, uint32_t f_pwm) {
    // Comprueba si se trata del periférico PWM correcto
    if (pwm_comprueba(base) != 0) {
        return -1;
    }

    // Calcula el PRESC más pequeño que deja PERIODO en 16 bits para esa frecuencia
    uint32_t presc = pwm_ctrl_presc(base);
    while ((uint64_t)f_pwm * (presc + 1) > (1 << 16)) {
        presc++;
    }

    // Pone los cuatro CMP a 0
    PWM_REG(base, PWM_CMP0_OFS) &= ~PWM_CAMPO(PWM_CTRL_MSK, PWM_CMP0_VALOR_POS);
    PWM_REG(base, PWM_CMP1_OFS) &= ~PWM_CAMPO(PWM_CTRL_MSK, PWM_CMP1_VALOR_POS);
    PWM_REG(base, PWM_CMP2_OFS) &= ~PWM_CAMPO(PWM_CTRL_MSK, PWM_CMP2_VALOR_POS);
    PWM_REG(base, PWM_CMP3_OFS) &= ~PWM_CAMPO(PWM_CTRL_MSK, PWM_CMP3_VALOR_POS);

    // Borra FIN
    pwm_borra_estado_fin(base);

    // Pone el PRESC y arranca
    pwm_pon_ctrl_presc(base, presc);
    uint32_t ctrl = pwm_ctrl_en(base) | (1 << PWM_CTRL_IRQ_EN_POS);
    pwm_pon_ctrl_en(base, ctrl);

    return 0;
}

void pwm_ciclo(uintptr_t base, int canal, uint32_t milisimas) {
    // Redondea a la millésima más cercana
    if (milisimas > 1000) {
        milisimas = 1000;
    }

    // Pone el CMP correspondiente al valor de milisimas
    switch (canal) {
        case 0:
            PWM_REG(base, PWM_CMP0_OFS) = PWM_CAMPO(PWM_CTRL_MSK, PWM_CMP0_VALOR_POS) | (milisimas << PWM_CMP0_VALOR_POS);
            break;
        case 1:
            PWM_REG(base, PWM_CMP1_OFS) = PWM_CAMPO(PWM_CTRL_MSK, PWM_CMP1_VALOR_POS) | (milisimas << PWM_CMP1_VALOR_POS);
            break;
        case 2:
            PWM_REG(base, PWM_CMP2_OFS) = PWM_CAMPO(PWM_CTRL_MSK, PWM_CMP2_VALOR_POS) | (milisamas << PWM_CMP2_VALOR_POS);
            break;
        case 3:
            PWM_REG(base, PWM_CMP3_OFS) = PWM_CAMPO(PWM_CTRL_MSK, PWM_CMP3_VALOR_POS) | (milisimas << PWM_CMP3_VALOR_POS);
            break;
    }
}

int pwm_fin(uintptr_t base) {
    // Devuelve el valor de FIN y lo borra
    uint32_t fin = pwm_estado_fin(base);
    pwm_borra_estado_fin(base);

    return fin;
}
