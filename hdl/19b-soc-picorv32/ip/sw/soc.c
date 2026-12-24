/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "soc.h"

int soc_comprueba(uintptr_t base)
{
    return SOC_REG(base, SOC_ID_OFS) == SOC_ID ? 0 : -1;
}

uint32_t soc_ctrl_en(uintptr_t base)
{
    return SOC_CAMPO(SOC_REG(base, SOC_CTRL_OFS), SOC_CTRL_EN);
}

void soc_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = SOC_REG(base, SOC_CTRL_OFS);   /* un w1c a 1 se borraría */
    SOC_REG(base, SOC_CTRL_OFS) = (r & ~SOC_CTRL_EN_MSK) | SOC_PON(SOC_CTRL_EN, v);
}

uint32_t soc_ctrl_irq_en(uintptr_t base)
{
    return SOC_CAMPO(SOC_REG(base, SOC_CTRL_OFS), SOC_CTRL_IRQ_EN);
}

void soc_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = SOC_REG(base, SOC_CTRL_OFS);   /* un w1c a 1 se borraría */
    SOC_REG(base, SOC_CTRL_OFS) = (r & ~SOC_CTRL_IRQ_EN_MSK) | SOC_PON(SOC_CTRL_IRQ_EN, v);
}

uint32_t soc_estado_dato(uintptr_t base)
{
    return SOC_CAMPO(SOC_REG(base, SOC_ESTADO_OFS), SOC_ESTADO_DATO);
}

void soc_borra_estado_dato(uintptr_t base)
{
    SOC_REG(base, SOC_ESTADO_OFS) = SOC_ESTADO_DATO_MSK;
}

uint32_t soc_estado_trap(uintptr_t base)
{
    return SOC_CAMPO(SOC_REG(base, SOC_ESTADO_OFS), SOC_ESTADO_TRAP);
}

uint32_t soc_estado_desb(uintptr_t base)
{
    return SOC_CAMPO(SOC_REG(base, SOC_ESTADO_OFS), SOC_ESTADO_DESB);
}

void soc_borra_estado_desb(uintptr_t base)
{
    SOC_REG(base, SOC_ESTADO_OFS) = SOC_ESTADO_DESB_MSK;
}

uint32_t soc_estado_ocupacion(uintptr_t base)
{
    return SOC_CAMPO(SOC_REG(base, SOC_ESTADO_OFS), SOC_ESTADO_OCUPACION);
}
