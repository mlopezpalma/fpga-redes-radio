/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "cfar.h"

int cfar_comprueba(uintptr_t base)
{
    return CFAR_REG(base, CFAR_ID_OFS) == CFAR_ID ? 0 : -1;
}

uint32_t cfar_forma_tq(uintptr_t base)
{
    return CFAR_CAMPO(CFAR_REG(base, CFAR_FORMA_OFS), CFAR_FORMA_TQ);
}

uint32_t cfar_forma_ft(uintptr_t base)
{
    return CFAR_CAMPO(CFAR_REG(base, CFAR_FORMA_OFS), CFAR_FORMA_FT);
}

uint32_t cfar_forma_c(uintptr_t base)
{
    return CFAR_CAMPO(CFAR_REG(base, CFAR_FORMA_OFS), CFAR_FORMA_C);
}

uint32_t cfar_ctrl_irq_en(uintptr_t base)
{
    return CFAR_CAMPO(CFAR_REG(base, CFAR_CTRL_OFS), CFAR_CTRL_IRQ_EN);
}

void cfar_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = CFAR_REG(base, CFAR_CTRL_OFS);   /* un w1c a 1 se borraría */
    CFAR_REG(base, CFAR_CTRL_OFS) = (r & ~CFAR_CTRL_IRQ_EN_MSK) | CFAR_PON(CFAR_CTRL_IRQ_EN, v);
}

uint32_t cfar_estado_mascara(uintptr_t base)
{
    return CFAR_CAMPO(CFAR_REG(base, CFAR_ESTADO_OFS), CFAR_ESTADO_MASCARA);
}

void cfar_borra_estado_mascara(uintptr_t base)
{
    CFAR_REG(base, CFAR_ESTADO_OFS) = CFAR_ESTADO_MASCARA_MSK;
}

uint32_t cfar_estado_desb_det(uintptr_t base)
{
    return CFAR_CAMPO(CFAR_REG(base, CFAR_ESTADO_OFS), CFAR_ESTADO_DESB_DET);
}

void cfar_borra_estado_desb_det(uintptr_t base)
{
    CFAR_REG(base, CFAR_ESTADO_OFS) = CFAR_ESTADO_DESB_DET_MSK;
}

uint32_t cfar_estado_desb_ocu(uintptr_t base)
{
    return CFAR_CAMPO(CFAR_REG(base, CFAR_ESTADO_OFS), CFAR_ESTADO_DESB_OCU);
}

void cfar_borra_estado_desb_ocu(uintptr_t base)
{
    CFAR_REG(base, CFAR_ESTADO_OFS) = CFAR_ESTADO_DESB_OCU_MSK;
}

uint32_t cfar_estado_ocupado(uintptr_t base)
{
    return CFAR_CAMPO(CFAR_REG(base, CFAR_ESTADO_OFS), CFAR_ESTADO_OCUPADO);
}
