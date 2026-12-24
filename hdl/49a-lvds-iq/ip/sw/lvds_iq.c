/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "lvds_iq.h"

int lvds_iq_comprueba(uintptr_t base)
{
    return LVDS_IQ_REG(base, LVDS_IQ_ID_OFS) == LVDS_IQ_ID ? 0 : -1;
}

uint32_t lvds_iq_ctrl_modo2r(uintptr_t base)
{
    return LVDS_IQ_CAMPO(LVDS_IQ_REG(base, LVDS_IQ_CTRL_OFS), LVDS_IQ_CTRL_MODO2R);
}

void lvds_iq_pon_ctrl_modo2r(uintptr_t base, uint32_t v)
{
    uint32_t r = LVDS_IQ_REG(base, LVDS_IQ_CTRL_OFS);   /* un w1c a 1 se borraría */
    LVDS_IQ_REG(base, LVDS_IQ_CTRL_OFS) = (r & ~LVDS_IQ_CTRL_MODO2R_MSK) | LVDS_IQ_PON(LVDS_IQ_CTRL_MODO2R, v);
}

uint32_t lvds_iq_ctrl_irq_en(uintptr_t base)
{
    return LVDS_IQ_CAMPO(LVDS_IQ_REG(base, LVDS_IQ_CTRL_OFS), LVDS_IQ_CTRL_IRQ_EN);
}

void lvds_iq_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = LVDS_IQ_REG(base, LVDS_IQ_CTRL_OFS);   /* un w1c a 1 se borraría */
    LVDS_IQ_REG(base, LVDS_IQ_CTRL_OFS) = (r & ~LVDS_IQ_CTRL_IRQ_EN_MSK) | LVDS_IQ_PON(LVDS_IQ_CTRL_IRQ_EN, v);
}

uint32_t lvds_iq_estado_eng(uintptr_t base)
{
    return LVDS_IQ_CAMPO(LVDS_IQ_REG(base, LVDS_IQ_ESTADO_OFS), LVDS_IQ_ESTADO_ENG);
}

uint32_t lvds_iq_estado_err(uintptr_t base)
{
    return LVDS_IQ_CAMPO(LVDS_IQ_REG(base, LVDS_IQ_ESTADO_OFS), LVDS_IQ_ESTADO_ERR);
}

void lvds_iq_borra_estado_err(uintptr_t base)
{
    LVDS_IQ_REG(base, LVDS_IQ_ESTADO_OFS) = LVDS_IQ_ESTADO_ERR_MSK;
}

uint32_t lvds_iq_estado_desb(uintptr_t base)
{
    return LVDS_IQ_CAMPO(LVDS_IQ_REG(base, LVDS_IQ_ESTADO_OFS), LVDS_IQ_ESTADO_DESB);
}

void lvds_iq_borra_estado_desb(uintptr_t base)
{
    LVDS_IQ_REG(base, LVDS_IQ_ESTADO_OFS) = LVDS_IQ_ESTADO_DESB_MSK;
}

uint32_t lvds_iq_ocupacion_valor(uintptr_t base)
{
    return LVDS_IQ_CAMPO(LVDS_IQ_REG(base, LVDS_IQ_OCUPACION_OFS), LVDS_IQ_OCUPACION_VALOR);
}
