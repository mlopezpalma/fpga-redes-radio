#include "hdl/38c-pwm/ip/sw/pwm_centrado.h"

int pwm_inicia(uintptr_t base, uint32_t per, uint32_t tm) {
    if (per < 2) return -1;

    int resultado = pwm_centrado_comprueba(base);
    if (resultado != 0) return -1;

    PWM_CENTRADO_REG(base, PWM_CENTRADO_PER_OFS) =
        PWM_CENTRADO_PON(PWM_CENTRADO_PER_VALOR_POS, per);
    PWM_CENTRADO_REG(base, PWM_CENTRADO_TM_OFS) =
        PWM_CENTRADO_PON(PWM_CENTRADO_TM_VALOR_POS, tm);

    PWM_CENTRADO_REG(base, PWM_CENTRADO_CTRL_OFS) |=
        PWM_CENTRADO_PON(PWM_CENTRADO_CTRL_EN_POS, 1);
    PWM_CENTRADO_REG(base, PWM_CENTRADO_CTRL_OFS) |=
        PWM_CENTRADO_PON(PWM_CENTRADO_CTRL_IRQ_EN_POS, 1);

    return 0;
}

void pwm_valle(uintptr_t base, int32_t u, int32_t umax) {
    uint32_t ciclo = (u + umax) * PWM_CENTRADO_REG(base, PWM_CENTRADO_PER_OFS) /
                     (2 * umax);
    ciclo = (ciclo < 0) ? 0 : ((ciclo > PWM_CENTRADO_REG(base,
                                                        PWM_CENTRADO_PER_OFS)) ?
                                 PWM_CENTRADO_REG(base, PWM_CENTRADO_PER_OFS)
                                 : ciclo);

    PWM_CENTRADO_REG(base, PWM_CENTRADO_ESTADO_OFS) &=
        ~PWM_CENTRADO_PON(PWM_CENTRADO_ESTADO_VALLE_POS_MSK, 1);
    PWM_CENTRADO_REG(base, PWM_CENTRADO_CICLO_OFS) =
        PWM_CENTRADO_PON(PWM_CENTRADO_CICLO_VALOR_POS, ciclo);

    PWM_CENTRADO_REG(base, PWM_CENTRADO_ESTADO_OFS) |=
        PWM_CENTRADO_PON(PWM_CENTRADO_ESTADO_VALLE_MSK, 1);
}
