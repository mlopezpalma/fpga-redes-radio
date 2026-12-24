/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "sistolico.h"

int sistolico_comprueba(uintptr_t base)
{
    return SISTOLICO_REG(base, SISTOLICO_ID_OFS) == SISTOLICO_ID ? 0 : -1;
}

uint32_t sistolico_forma_n(uintptr_t base)
{
    return SISTOLICO_CAMPO(SISTOLICO_REG(base, SISTOLICO_FORMA_OFS), SISTOLICO_FORMA_N);
}

uint32_t sistolico_forma_w(uintptr_t base)
{
    return SISTOLICO_CAMPO(SISTOLICO_REG(base, SISTOLICO_FORMA_OFS), SISTOLICO_FORMA_W);
}

uint32_t sistolico_forma_acc(uintptr_t base)
{
    return SISTOLICO_CAMPO(SISTOLICO_REG(base, SISTOLICO_FORMA_OFS), SISTOLICO_FORMA_ACC);
}

uint32_t sistolico_ctrl_irq_en(uintptr_t base)
{
    return SISTOLICO_CAMPO(SISTOLICO_REG(base, SISTOLICO_CTRL_OFS), SISTOLICO_CTRL_IRQ_EN);
}

void sistolico_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = SISTOLICO_REG(base, SISTOLICO_CTRL_OFS);   /* un w1c a 1 se borraría */
    SISTOLICO_REG(base, SISTOLICO_CTRL_OFS) = (r & ~SISTOLICO_CTRL_IRQ_EN_MSK) | SISTOLICO_PON(SISTOLICO_CTRL_IRQ_EN, v);
}

uint32_t sistolico_estado_c(uintptr_t base)
{
    return SISTOLICO_CAMPO(SISTOLICO_REG(base, SISTOLICO_ESTADO_OFS), SISTOLICO_ESTADO_C);
}

void sistolico_borra_estado_c(uintptr_t base)
{
    SISTOLICO_REG(base, SISTOLICO_ESTADO_OFS) = SISTOLICO_ESTADO_C_MSK;
}

uint32_t sistolico_estado_desb(uintptr_t base)
{
    return SISTOLICO_CAMPO(SISTOLICO_REG(base, SISTOLICO_ESTADO_OFS), SISTOLICO_ESTADO_DESB);
}

void sistolico_borra_estado_desb(uintptr_t base)
{
    SISTOLICO_REG(base, SISTOLICO_ESTADO_OFS) = SISTOLICO_ESTADO_DESB_MSK;
}

uint32_t sistolico_ocupacion_valor(uintptr_t base)
{
    return SISTOLICO_CAMPO(SISTOLICO_REG(base, SISTOLICO_OCUPACION_OFS), SISTOLICO_OCUPACION_VALOR);
}
