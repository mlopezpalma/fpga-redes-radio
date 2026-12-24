/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "anomalias.h"

int anomalias_comprueba(uintptr_t base)
{
    return ANOMALIAS_REG(base, ANOMALIAS_ID_OFS) == ANOMALIAS_ID ? 0 : -1;
}

uint32_t anomalias_ctrl_irq_en(uintptr_t base)
{
    return ANOMALIAS_CAMPO(ANOMALIAS_REG(base, ANOMALIAS_CTRL_OFS), ANOMALIAS_CTRL_IRQ_EN);
}

void anomalias_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = ANOMALIAS_REG(base, ANOMALIAS_CTRL_OFS);   /* un w1c a 1 se borraría */
    ANOMALIAS_REG(base, ANOMALIAS_CTRL_OFS) = (r & ~ANOMALIAS_CTRL_IRQ_EN_MSK) | ANOMALIAS_PON(ANOMALIAS_CTRL_IRQ_EN, v);
}

uint32_t anomalias_estado_trama(uintptr_t base)
{
    return ANOMALIAS_CAMPO(ANOMALIAS_REG(base, ANOMALIAS_ESTADO_OFS), ANOMALIAS_ESTADO_TRAMA);
}

void anomalias_borra_estado_trama(uintptr_t base)
{
    ANOMALIAS_REG(base, ANOMALIAS_ESTADO_OFS) = ANOMALIAS_ESTADO_TRAMA_MSK;
}

uint32_t anomalias_estado_desb_res(uintptr_t base)
{
    return ANOMALIAS_CAMPO(ANOMALIAS_REG(base, ANOMALIAS_ESTADO_OFS), ANOMALIAS_ESTADO_DESB_RES);
}

void anomalias_borra_estado_desb_res(uintptr_t base)
{
    ANOMALIAS_REG(base, ANOMALIAS_ESTADO_OFS) = ANOMALIAS_ESTADO_DESB_RES_MSK;
}

uint32_t anomalias_estado_desb_cls(uintptr_t base)
{
    return ANOMALIAS_CAMPO(ANOMALIAS_REG(base, ANOMALIAS_ESTADO_OFS), ANOMALIAS_ESTADO_DESB_CLS);
}

void anomalias_borra_estado_desb_cls(uintptr_t base)
{
    ANOMALIAS_REG(base, ANOMALIAS_ESTADO_OFS) = ANOMALIAS_ESTADO_DESB_CLS_MSK;
}
