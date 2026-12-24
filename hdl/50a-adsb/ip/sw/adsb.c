/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "adsb.h"

int adsb_comprueba(uintptr_t base)
{
    return ADSB_REG(base, ADSB_ID_OFS) == ADSB_ID ? 0 : -1;
}

uint32_t adsb_umbral_valor(uintptr_t base)
{
    return ADSB_CAMPO(ADSB_REG(base, ADSB_UMBRAL_OFS), ADSB_UMBRAL_VALOR);
}

void adsb_pon_umbral_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = ADSB_REG(base, ADSB_UMBRAL_OFS);   /* un w1c a 1 se borraría */
    ADSB_REG(base, ADSB_UMBRAL_OFS) = (r & ~ADSB_UMBRAL_VALOR_MSK) | ADSB_PON(ADSB_UMBRAL_VALOR, v);
}

uint32_t adsb_ctrl_irq_en(uintptr_t base)
{
    return ADSB_CAMPO(ADSB_REG(base, ADSB_CTRL_OFS), ADSB_CTRL_IRQ_EN);
}

void adsb_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = ADSB_REG(base, ADSB_CTRL_OFS);   /* un w1c a 1 se borraría */
    ADSB_REG(base, ADSB_CTRL_OFS) = (r & ~ADSB_CTRL_IRQ_EN_MSK) | ADSB_PON(ADSB_CTRL_IRQ_EN, v);
}

uint32_t adsb_estado_msg(uintptr_t base)
{
    return ADSB_CAMPO(ADSB_REG(base, ADSB_ESTADO_OFS), ADSB_ESTADO_MSG);
}

void adsb_borra_estado_msg(uintptr_t base)
{
    ADSB_REG(base, ADSB_ESTADO_OFS) = ADSB_ESTADO_MSG_MSK;
}

uint32_t adsb_estado_desb(uintptr_t base)
{
    return ADSB_CAMPO(ADSB_REG(base, ADSB_ESTADO_OFS), ADSB_ESTADO_DESB);
}

void adsb_borra_estado_desb(uintptr_t base)
{
    ADSB_REG(base, ADSB_ESTADO_OFS) = ADSB_ESTADO_DESB_MSK;
}

uint32_t adsb_ocupacion_valor(uintptr_t base)
{
    return ADSB_CAMPO(ADSB_REG(base, ADSB_OCUPACION_OFS), ADSB_OCUPACION_VALOR);
}
