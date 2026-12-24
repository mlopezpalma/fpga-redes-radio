/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "svpwm.h"

int svpwm_comprueba(uintptr_t base)
{
    return SVPWM_REG(base, SVPWM_ID_OFS) == SVPWM_ID ? 0 : -1;
}

uint32_t svpwm_ctrl_en(uintptr_t base)
{
    return SVPWM_CAMPO(SVPWM_REG(base, SVPWM_CTRL_OFS), SVPWM_CTRL_EN);
}

void svpwm_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = SVPWM_REG(base, SVPWM_CTRL_OFS);   /* un w1c a 1 se borraría */
    SVPWM_REG(base, SVPWM_CTRL_OFS) = (r & ~SVPWM_CTRL_EN_MSK) | SVPWM_PON(SVPWM_CTRL_EN, v);
}

uint32_t svpwm_ctrl_irq_en(uintptr_t base)
{
    return SVPWM_CAMPO(SVPWM_REG(base, SVPWM_CTRL_OFS), SVPWM_CTRL_IRQ_EN);
}

void svpwm_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = SVPWM_REG(base, SVPWM_CTRL_OFS);   /* un w1c a 1 se borraría */
    SVPWM_REG(base, SVPWM_CTRL_OFS) = (r & ~SVPWM_CTRL_IRQ_EN_MSK) | SVPWM_PON(SVPWM_CTRL_IRQ_EN, v);
}

uint32_t svpwm_estado_pico(uintptr_t base)
{
    return SVPWM_CAMPO(SVPWM_REG(base, SVPWM_ESTADO_OFS), SVPWM_ESTADO_PICO);
}

void svpwm_borra_estado_pico(uintptr_t base)
{
    SVPWM_REG(base, SVPWM_ESTADO_OFS) = SVPWM_ESTADO_PICO_MSK;
}

uint32_t svpwm_estado_desb(uintptr_t base)
{
    return SVPWM_CAMPO(SVPWM_REG(base, SVPWM_ESTADO_OFS), SVPWM_ESTADO_DESB);
}

void svpwm_borra_estado_desb(uintptr_t base)
{
    SVPWM_REG(base, SVPWM_ESTADO_OFS) = SVPWM_ESTADO_DESB_MSK;
}

uint32_t svpwm_estado_ocupacion(uintptr_t base)
{
    return SVPWM_CAMPO(SVPWM_REG(base, SVPWM_ESTADO_OFS), SVPWM_ESTADO_OCUPACION);
}
