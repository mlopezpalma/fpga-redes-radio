/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "radio_cognitiva.h"

int radio_cognitiva_comprueba(uintptr_t base)
{
    return RADIO_COGNITIVA_REG(base, RADIO_COGNITIVA_ID_OFS) == RADIO_COGNITIVA_ID ? 0 : -1;
}

void radio_cognitiva_dispara_ctrl_barre(uintptr_t base)
{
    RADIO_COGNITIVA_REG(base, RADIO_COGNITIVA_CTRL_OFS) = RADIO_COGNITIVA_CTRL_BARRE_MSK;
}

uint32_t radio_cognitiva_ctrl_irq_en(uintptr_t base)
{
    return RADIO_COGNITIVA_CAMPO(RADIO_COGNITIVA_REG(base, RADIO_COGNITIVA_CTRL_OFS), RADIO_COGNITIVA_CTRL_IRQ_EN);
}

void radio_cognitiva_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = RADIO_COGNITIVA_REG(base, RADIO_COGNITIVA_CTRL_OFS);   /* un w1c a 1 se borraría */
    RADIO_COGNITIVA_REG(base, RADIO_COGNITIVA_CTRL_OFS) = (r & ~RADIO_COGNITIVA_CTRL_IRQ_EN_MSK) | RADIO_COGNITIVA_PON(RADIO_COGNITIVA_CTRL_IRQ_EN, v);
}

uint32_t radio_cognitiva_estado_fin(uintptr_t base)
{
    return RADIO_COGNITIVA_CAMPO(RADIO_COGNITIVA_REG(base, RADIO_COGNITIVA_ESTADO_OFS), RADIO_COGNITIVA_ESTADO_FIN);
}

void radio_cognitiva_borra_estado_fin(uintptr_t base)
{
    RADIO_COGNITIVA_REG(base, RADIO_COGNITIVA_ESTADO_OFS) = RADIO_COGNITIVA_ESTADO_FIN_MSK;
}

uint32_t radio_cognitiva_estado_desb_ocu(uintptr_t base)
{
    return RADIO_COGNITIVA_CAMPO(RADIO_COGNITIVA_REG(base, RADIO_COGNITIVA_ESTADO_OFS), RADIO_COGNITIVA_ESTADO_DESB_OCU);
}

void radio_cognitiva_borra_estado_desb_ocu(uintptr_t base)
{
    RADIO_COGNITIVA_REG(base, RADIO_COGNITIVA_ESTADO_OFS) = RADIO_COGNITIVA_ESTADO_DESB_OCU_MSK;
}

uint32_t radio_cognitiva_estado_desb_cls(uintptr_t base)
{
    return RADIO_COGNITIVA_CAMPO(RADIO_COGNITIVA_REG(base, RADIO_COGNITIVA_ESTADO_OFS), RADIO_COGNITIVA_ESTADO_DESB_CLS);
}

void radio_cognitiva_borra_estado_desb_cls(uintptr_t base)
{
    RADIO_COGNITIVA_REG(base, RADIO_COGNITIVA_ESTADO_OFS) = RADIO_COGNITIVA_ESTADO_DESB_CLS_MSK;
}
