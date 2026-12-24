/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "pwm_centrado.h"

int pwm_centrado_comprueba(uintptr_t base)
{
    return PWM_CENTRADO_REG(base, PWM_CENTRADO_ID_OFS) == PWM_CENTRADO_ID ? 0 : -1;
}

uint32_t pwm_centrado_ctrl_en(uintptr_t base)
{
    return PWM_CENTRADO_CAMPO(PWM_CENTRADO_REG(base, PWM_CENTRADO_CTRL_OFS), PWM_CENTRADO_CTRL_EN);
}

void pwm_centrado_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = PWM_CENTRADO_REG(base, PWM_CENTRADO_CTRL_OFS);   /* un w1c a 1 se borraría */
    PWM_CENTRADO_REG(base, PWM_CENTRADO_CTRL_OFS) = (r & ~PWM_CENTRADO_CTRL_EN_MSK) | PWM_CENTRADO_PON(PWM_CENTRADO_CTRL_EN, v);
}

uint32_t pwm_centrado_ctrl_irq_en(uintptr_t base)
{
    return PWM_CENTRADO_CAMPO(PWM_CENTRADO_REG(base, PWM_CENTRADO_CTRL_OFS), PWM_CENTRADO_CTRL_IRQ_EN);
}

void pwm_centrado_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = PWM_CENTRADO_REG(base, PWM_CENTRADO_CTRL_OFS);   /* un w1c a 1 se borraría */
    PWM_CENTRADO_REG(base, PWM_CENTRADO_CTRL_OFS) = (r & ~PWM_CENTRADO_CTRL_IRQ_EN_MSK) | PWM_CENTRADO_PON(PWM_CENTRADO_CTRL_IRQ_EN, v);
}

uint32_t pwm_centrado_estado_valle(uintptr_t base)
{
    return PWM_CENTRADO_CAMPO(PWM_CENTRADO_REG(base, PWM_CENTRADO_ESTADO_OFS), PWM_CENTRADO_ESTADO_VALLE);
}

void pwm_centrado_borra_estado_valle(uintptr_t base)
{
    PWM_CENTRADO_REG(base, PWM_CENTRADO_ESTADO_OFS) = PWM_CENTRADO_ESTADO_VALLE_MSK;
}

uint32_t pwm_centrado_per_valor(uintptr_t base)
{
    return PWM_CENTRADO_CAMPO(PWM_CENTRADO_REG(base, PWM_CENTRADO_PER_OFS), PWM_CENTRADO_PER_VALOR);
}

void pwm_centrado_pon_per_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PWM_CENTRADO_REG(base, PWM_CENTRADO_PER_OFS);   /* un w1c a 1 se borraría */
    PWM_CENTRADO_REG(base, PWM_CENTRADO_PER_OFS) = (r & ~PWM_CENTRADO_PER_VALOR_MSK) | PWM_CENTRADO_PON(PWM_CENTRADO_PER_VALOR, v);
}

uint32_t pwm_centrado_ciclo_valor(uintptr_t base)
{
    return PWM_CENTRADO_CAMPO(PWM_CENTRADO_REG(base, PWM_CENTRADO_CICLO_OFS), PWM_CENTRADO_CICLO_VALOR);
}

void pwm_centrado_pon_ciclo_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PWM_CENTRADO_REG(base, PWM_CENTRADO_CICLO_OFS);   /* un w1c a 1 se borraría */
    PWM_CENTRADO_REG(base, PWM_CENTRADO_CICLO_OFS) = (r & ~PWM_CENTRADO_CICLO_VALOR_MSK) | PWM_CENTRADO_PON(PWM_CENTRADO_CICLO_VALOR, v);
}

uint32_t pwm_centrado_tm_valor(uintptr_t base)
{
    return PWM_CENTRADO_CAMPO(PWM_CENTRADO_REG(base, PWM_CENTRADO_TM_OFS), PWM_CENTRADO_TM_VALOR);
}

void pwm_centrado_pon_tm_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PWM_CENTRADO_REG(base, PWM_CENTRADO_TM_OFS);   /* un w1c a 1 se borraría */
    PWM_CENTRADO_REG(base, PWM_CENTRADO_TM_OFS) = (r & ~PWM_CENTRADO_TM_VALOR_MSK) | PWM_CENTRADO_PON(PWM_CENTRADO_TM_VALOR, v);
}
