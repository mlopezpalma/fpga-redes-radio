/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "palabras.h"

int palabras_comprueba(uintptr_t base)
{
    return PALABRAS_REG(base, PALABRAS_ID_OFS) == PALABRAS_ID ? 0 : -1;
}

uint32_t palabras_forma_n0(uintptr_t base)
{
    return PALABRAS_CAMPO(PALABRAS_REG(base, PALABRAS_FORMA_OFS), PALABRAS_FORMA_N0);
}

uint32_t palabras_forma_n1(uintptr_t base)
{
    return PALABRAS_CAMPO(PALABRAS_REG(base, PALABRAS_FORMA_OFS), PALABRAS_FORMA_N1);
}

uint32_t palabras_forma_n2(uintptr_t base)
{
    return PALABRAS_CAMPO(PALABRAS_REG(base, PALABRAS_FORMA_OFS), PALABRAS_FORMA_N2);
}

uint32_t palabras_ctrl_irq_en(uintptr_t base)
{
    return PALABRAS_CAMPO(PALABRAS_REG(base, PALABRAS_CTRL_OFS), PALABRAS_CTRL_IRQ_EN);
}

void palabras_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = PALABRAS_REG(base, PALABRAS_CTRL_OFS);   /* un w1c a 1 se borraría */
    PALABRAS_REG(base, PALABRAS_CTRL_OFS) = (r & ~PALABRAS_CTRL_IRQ_EN_MSK) | PALABRAS_PON(PALABRAS_CTRL_IRQ_EN, v);
}

uint32_t palabras_estado_res(uintptr_t base)
{
    return PALABRAS_CAMPO(PALABRAS_REG(base, PALABRAS_ESTADO_OFS), PALABRAS_ESTADO_RES);
}

void palabras_borra_estado_res(uintptr_t base)
{
    PALABRAS_REG(base, PALABRAS_ESTADO_OFS) = PALABRAS_ESTADO_RES_MSK;
}

uint32_t palabras_estado_desb(uintptr_t base)
{
    return PALABRAS_CAMPO(PALABRAS_REG(base, PALABRAS_ESTADO_OFS), PALABRAS_ESTADO_DESB);
}

void palabras_borra_estado_desb(uintptr_t base)
{
    PALABRAS_REG(base, PALABRAS_ESTADO_OFS) = PALABRAS_ESTADO_DESB_MSK;
}

uint32_t palabras_estado_listo(uintptr_t base)
{
    return PALABRAS_CAMPO(PALABRAS_REG(base, PALABRAS_ESTADO_OFS), PALABRAS_ESTADO_LISTO);
}

uint32_t palabras_ocupacion_valor(uintptr_t base)
{
    return PALABRAS_CAMPO(PALABRAS_REG(base, PALABRAS_OCUPACION_OFS), PALABRAS_OCUPACION_VALOR);
}
