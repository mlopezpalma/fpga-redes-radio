/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "correlador.h"

int correlador_comprueba(uintptr_t base)
{
    return CORRELADOR_REG(base, CORRELADOR_ID_OFS) == CORRELADOR_ID ? 0 : -1;
}

uint32_t correlador_ctrl_en(uintptr_t base)
{
    return CORRELADOR_CAMPO(CORRELADOR_REG(base, CORRELADOR_CTRL_OFS), CORRELADOR_CTRL_EN);
}

void correlador_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = CORRELADOR_REG(base, CORRELADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    CORRELADOR_REG(base, CORRELADOR_CTRL_OFS) = (r & ~CORRELADOR_CTRL_EN_MSK) | CORRELADOR_PON(CORRELADOR_CTRL_EN, v);
}

uint32_t correlador_ctrl_irq_en(uintptr_t base)
{
    return CORRELADOR_CAMPO(CORRELADOR_REG(base, CORRELADOR_CTRL_OFS), CORRELADOR_CTRL_IRQ_EN);
}

void correlador_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = CORRELADOR_REG(base, CORRELADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    CORRELADOR_REG(base, CORRELADOR_CTRL_OFS) = (r & ~CORRELADOR_CTRL_IRQ_EN_MSK) | CORRELADOR_PON(CORRELADOR_CTRL_IRQ_EN, v);
}

uint32_t correlador_muestras_valor(uintptr_t base)
{
    return CORRELADOR_CAMPO(CORRELADOR_REG(base, CORRELADOR_MUESTRAS_OFS), CORRELADOR_MUESTRAS_VALOR);
}

uint32_t correlador_estado_bloque(uintptr_t base)
{
    return CORRELADOR_CAMPO(CORRELADOR_REG(base, CORRELADOR_ESTADO_OFS), CORRELADOR_ESTADO_BLOQUE);
}

void correlador_borra_estado_bloque(uintptr_t base)
{
    CORRELADOR_REG(base, CORRELADOR_ESTADO_OFS) = CORRELADOR_ESTADO_BLOQUE_MSK;
}

uint32_t correlador_estado_desb(uintptr_t base)
{
    return CORRELADOR_CAMPO(CORRELADOR_REG(base, CORRELADOR_ESTADO_OFS), CORRELADOR_ESTADO_DESB);
}

void correlador_borra_estado_desb(uintptr_t base)
{
    CORRELADOR_REG(base, CORRELADOR_ESTADO_OFS) = CORRELADOR_ESTADO_DESB_MSK;
}

uint32_t correlador_estado_ocupacion(uintptr_t base)
{
    return CORRELADOR_CAMPO(CORRELADOR_REG(base, CORRELADOR_ESTADO_OFS), CORRELADOR_ESTADO_OCUPACION);
}
