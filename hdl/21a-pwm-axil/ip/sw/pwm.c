/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "pwm.h"

int pwm_comprueba(uintptr_t base)
{
    return PWM_REG(base, PWM_ID_OFS) == PWM_ID ? 0 : -1;
}

uint32_t pwm_ctrl_en(uintptr_t base)
{
    return PWM_CAMPO(PWM_REG(base, PWM_CTRL_OFS), PWM_CTRL_EN);
}

void pwm_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = PWM_REG(base, PWM_CTRL_OFS);   /* un w1c a 1 se borraría */
    PWM_REG(base, PWM_CTRL_OFS) = (r & ~PWM_CTRL_EN_MSK) | PWM_PON(PWM_CTRL_EN, v);
}

uint32_t pwm_ctrl_irq_en(uintptr_t base)
{
    return PWM_CAMPO(PWM_REG(base, PWM_CTRL_OFS), PWM_CTRL_IRQ_EN);
}

void pwm_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = PWM_REG(base, PWM_CTRL_OFS);   /* un w1c a 1 se borraría */
    PWM_REG(base, PWM_CTRL_OFS) = (r & ~PWM_CTRL_IRQ_EN_MSK) | PWM_PON(PWM_CTRL_IRQ_EN, v);
}

uint32_t pwm_ctrl_presc(uintptr_t base)
{
    return PWM_CAMPO(PWM_REG(base, PWM_CTRL_OFS), PWM_CTRL_PRESC);
}

void pwm_pon_ctrl_presc(uintptr_t base, uint32_t v)
{
    uint32_t r = PWM_REG(base, PWM_CTRL_OFS);   /* un w1c a 1 se borraría */
    PWM_REG(base, PWM_CTRL_OFS) = (r & ~PWM_CTRL_PRESC_MSK) | PWM_PON(PWM_CTRL_PRESC, v);
}

uint32_t pwm_estado_fin(uintptr_t base)
{
    return PWM_CAMPO(PWM_REG(base, PWM_ESTADO_OFS), PWM_ESTADO_FIN);
}

void pwm_borra_estado_fin(uintptr_t base)
{
    PWM_REG(base, PWM_ESTADO_OFS) = PWM_ESTADO_FIN_MSK;
}

uint32_t pwm_periodo_valor(uintptr_t base)
{
    return PWM_CAMPO(PWM_REG(base, PWM_PERIODO_OFS), PWM_PERIODO_VALOR);
}

void pwm_pon_periodo_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PWM_REG(base, PWM_PERIODO_OFS);   /* un w1c a 1 se borraría */
    PWM_REG(base, PWM_PERIODO_OFS) = (r & ~PWM_PERIODO_VALOR_MSK) | PWM_PON(PWM_PERIODO_VALOR, v);
}

uint32_t pwm_cuenta_valor(uintptr_t base)
{
    return PWM_CAMPO(PWM_REG(base, PWM_CUENTA_OFS), PWM_CUENTA_VALOR);
}

uint32_t pwm_cmp0_valor(uintptr_t base)
{
    return PWM_CAMPO(PWM_REG(base, PWM_CMP0_OFS), PWM_CMP0_VALOR);
}

void pwm_pon_cmp0_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PWM_REG(base, PWM_CMP0_OFS);   /* un w1c a 1 se borraría */
    PWM_REG(base, PWM_CMP0_OFS) = (r & ~PWM_CMP0_VALOR_MSK) | PWM_PON(PWM_CMP0_VALOR, v);
}

uint32_t pwm_cmp1_valor(uintptr_t base)
{
    return PWM_CAMPO(PWM_REG(base, PWM_CMP1_OFS), PWM_CMP1_VALOR);
}

void pwm_pon_cmp1_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PWM_REG(base, PWM_CMP1_OFS);   /* un w1c a 1 se borraría */
    PWM_REG(base, PWM_CMP1_OFS) = (r & ~PWM_CMP1_VALOR_MSK) | PWM_PON(PWM_CMP1_VALOR, v);
}

uint32_t pwm_cmp2_valor(uintptr_t base)
{
    return PWM_CAMPO(PWM_REG(base, PWM_CMP2_OFS), PWM_CMP2_VALOR);
}

void pwm_pon_cmp2_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PWM_REG(base, PWM_CMP2_OFS);   /* un w1c a 1 se borraría */
    PWM_REG(base, PWM_CMP2_OFS) = (r & ~PWM_CMP2_VALOR_MSK) | PWM_PON(PWM_CMP2_VALOR, v);
}

uint32_t pwm_cmp3_valor(uintptr_t base)
{
    return PWM_CAMPO(PWM_REG(base, PWM_CMP3_OFS), PWM_CMP3_VALOR);
}

void pwm_pon_cmp3_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PWM_REG(base, PWM_CMP3_OFS);   /* un w1c a 1 se borraría */
    PWM_REG(base, PWM_CMP3_OFS) = (r & ~PWM_CMP3_VALOR_MSK) | PWM_PON(PWM_CMP3_VALOR, v);
}
