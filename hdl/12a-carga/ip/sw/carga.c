/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "carga.h"

int carga_comprueba(uintptr_t base)
{
    return CARGA_REG(base, CARGA_ID_OFS) == CARGA_ID ? 0 : -1;
}

uint32_t carga_ctrl_en(uintptr_t base)
{
    return CARGA_CAMPO(CARGA_REG(base, CARGA_CTRL_OFS), CARGA_CTRL_EN);
}

void carga_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = CARGA_REG(base, CARGA_CTRL_OFS);   /* un w1c a 1 se borraría */
    CARGA_REG(base, CARGA_CTRL_OFS) = (r & ~CARGA_CTRL_EN_MSK) | CARGA_PON(CARGA_CTRL_EN, v);
}

uint32_t carga_ctrl_irq_en(uintptr_t base)
{
    return CARGA_CAMPO(CARGA_REG(base, CARGA_CTRL_OFS), CARGA_CTRL_IRQ_EN);
}

void carga_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = CARGA_REG(base, CARGA_CTRL_OFS);   /* un w1c a 1 se borraría */
    CARGA_REG(base, CARGA_CTRL_OFS) = (r & ~CARGA_CTRL_IRQ_EN_MSK) | CARGA_PON(CARGA_CTRL_IRQ_EN, v);
}

uint32_t carga_estado_fin(uintptr_t base)
{
    return CARGA_CAMPO(CARGA_REG(base, CARGA_ESTADO_OFS), CARGA_ESTADO_FIN);
}

void carga_borra_estado_fin(uintptr_t base)
{
    CARGA_REG(base, CARGA_ESTADO_OFS) = CARGA_ESTADO_FIN_MSK;
}

uint32_t carga_estado_parada(uintptr_t base)
{
    return CARGA_CAMPO(CARGA_REG(base, CARGA_ESTADO_OFS), CARGA_ESTADO_PARADA);
}

uint32_t carga_firma_valor(uintptr_t base)
{
    return CARGA_CAMPO(CARGA_REG(base, CARGA_FIRMA_OFS), CARGA_FIRMA_VALOR);
}
