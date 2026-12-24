/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "integrador.h"

int integrador_comprueba(uintptr_t base)
{
    return INTEGRADOR_REG(base, INTEGRADOR_ID_OFS) == INTEGRADOR_ID ? 0 : -1;
}

uint32_t integrador_ctrl_en(uintptr_t base)
{
    return INTEGRADOR_CAMPO(INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS), INTEGRADOR_CTRL_EN);
}

void integrador_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS) = (r & ~INTEGRADOR_CTRL_EN_MSK) | INTEGRADOR_PON(INTEGRADOR_CTRL_EN, v);
}

uint32_t integrador_ctrl_resta(uintptr_t base)
{
    return INTEGRADOR_CAMPO(INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS), INTEGRADOR_CTRL_RESTA);
}

void integrador_pon_ctrl_resta(uintptr_t base, uint32_t v)
{
    uint32_t r = INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS) = (r & ~INTEGRADOR_CTRL_RESTA_MSK) | INTEGRADOR_PON(INTEGRADOR_CTRL_RESTA, v);
}

uint32_t integrador_ctrl_irq_en(uintptr_t base)
{
    return INTEGRADOR_CAMPO(INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS), INTEGRADOR_CTRL_IRQ_EN);
}

void integrador_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS) = (r & ~INTEGRADOR_CTRL_IRQ_EN_MSK) | INTEGRADOR_PON(INTEGRADOR_CTRL_IRQ_EN, v);
}

uint32_t integrador_estado_sat(uintptr_t base)
{
    return INTEGRADOR_CAMPO(INTEGRADOR_REG(base, INTEGRADOR_ESTADO_OFS), INTEGRADOR_ESTADO_SAT);
}

uint32_t integrador_estado_saturo(uintptr_t base)
{
    return INTEGRADOR_CAMPO(INTEGRADOR_REG(base, INTEGRADOR_ESTADO_OFS), INTEGRADOR_ESTADO_SATURO);
}

void integrador_borra_estado_saturo(uintptr_t base)
{
    INTEGRADOR_REG(base, INTEGRADOR_ESTADO_OFS) = INTEGRADOR_ESTADO_SATURO_MSK;
}

uint32_t integrador_acum_valor(uintptr_t base)
{
    return INTEGRADOR_CAMPO(INTEGRADOR_REG(base, INTEGRADOR_ACUM_OFS), INTEGRADOR_ACUM_VALOR);
}
