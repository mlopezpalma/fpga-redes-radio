/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "neurona.h"

int neurona_comprueba(uintptr_t base)
{
    return NEURONA_REG(base, NEURONA_ID_OFS) == NEURONA_ID ? 0 : -1;
}

uint32_t neurona_m0_valor(uintptr_t base)
{
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_M0_OFS), NEURONA_M0_VALOR);
}

void neurona_pon_m0_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = NEURONA_REG(base, NEURONA_M0_OFS);   /* un w1c a 1 se borraría */
    NEURONA_REG(base, NEURONA_M0_OFS) = (r & ~NEURONA_M0_VALOR_MSK) | NEURONA_PON(NEURONA_M0_VALOR, v);
}

uint32_t neurona_desp_valor(uintptr_t base)
{
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_DESP_OFS), NEURONA_DESP_VALOR);
}

void neurona_pon_desp_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = NEURONA_REG(base, NEURONA_DESP_OFS);   /* un w1c a 1 se borraría */
    NEURONA_REG(base, NEURONA_DESP_OFS) = (r & ~NEURONA_DESP_VALOR_MSK) | NEURONA_PON(NEURONA_DESP_VALOR, v);
}

uint32_t neurona_ctrl_irq_en(uintptr_t base)
{
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_CTRL_OFS), NEURONA_CTRL_IRQ_EN);
}

void neurona_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = NEURONA_REG(base, NEURONA_CTRL_OFS);   /* un w1c a 1 se borraría */
    NEURONA_REG(base, NEURONA_CTRL_OFS) = (r & ~NEURONA_CTRL_IRQ_EN_MSK) | NEURONA_PON(NEURONA_CTRL_IRQ_EN, v);
}

uint32_t neurona_estado_y(uintptr_t base)
{
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_ESTADO_OFS), NEURONA_ESTADO_Y);
}

void neurona_borra_estado_y(uintptr_t base)
{
    NEURONA_REG(base, NEURONA_ESTADO_OFS) = NEURONA_ESTADO_Y_MSK;
}

uint32_t neurona_estado_desb(uintptr_t base)
{
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_ESTADO_OFS), NEURONA_ESTADO_DESB);
}

void neurona_borra_estado_desb(uintptr_t base)
{
    NEURONA_REG(base, NEURONA_ESTADO_OFS) = NEURONA_ESTADO_DESB_MSK;
}

uint32_t neurona_ocupacion_valor(uintptr_t base)
{
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_OCUPACION_OFS), NEURONA_OCUPACION_VALOR);
}
