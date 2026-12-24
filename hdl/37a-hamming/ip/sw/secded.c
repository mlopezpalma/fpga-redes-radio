/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "secded.h"

int secded_comprueba(uintptr_t base)
{
    return SECDED_REG(base, SECDED_ID_OFS) == SECDED_ID ? 0 : -1;
}

uint32_t secded_ctrl_irq_en(uintptr_t base)
{
    return SECDED_CAMPO(SECDED_REG(base, SECDED_CTRL_OFS), SECDED_CTRL_IRQ_EN);
}

void secded_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = SECDED_REG(base, SECDED_CTRL_OFS);   /* un w1c a 1 se borraría */
    SECDED_REG(base, SECDED_CTRL_OFS) = (r & ~SECDED_CTRL_IRQ_EN_MSK) | SECDED_PON(SECDED_CTRL_IRQ_EN, v);
}

uint32_t secded_estado_simple(uintptr_t base)
{
    return SECDED_CAMPO(SECDED_REG(base, SECDED_ESTADO_OFS), SECDED_ESTADO_SIMPLE);
}

void secded_borra_estado_simple(uintptr_t base)
{
    SECDED_REG(base, SECDED_ESTADO_OFS) = SECDED_ESTADO_SIMPLE_MSK;
}

uint32_t secded_estado_doble(uintptr_t base)
{
    return SECDED_CAMPO(SECDED_REG(base, SECDED_ESTADO_OFS), SECDED_ESTADO_DOBLE);
}

void secded_borra_estado_doble(uintptr_t base)
{
    SECDED_REG(base, SECDED_ESTADO_OFS) = SECDED_ESTADO_DOBLE_MSK;
}

uint32_t secded_estado_desb_pal(uintptr_t base)
{
    return SECDED_CAMPO(SECDED_REG(base, SECDED_ESTADO_OFS), SECDED_ESTADO_DESB_PAL);
}

void secded_borra_estado_desb_pal(uintptr_t base)
{
    SECDED_REG(base, SECDED_ESTADO_OFS) = SECDED_ESTADO_DESB_PAL_MSK;
}

uint32_t secded_estado_desb_dec(uintptr_t base)
{
    return SECDED_CAMPO(SECDED_REG(base, SECDED_ESTADO_OFS), SECDED_ESTADO_DESB_DEC);
}

void secded_borra_estado_desb_dec(uintptr_t base)
{
    SECDED_REG(base, SECDED_ESTADO_OFS) = SECDED_ESTADO_DESB_DEC_MSK;
}

uint32_t secded_sindrome_valor(uintptr_t base)
{
    return SECDED_CAMPO(SECDED_REG(base, SECDED_SINDROME_OFS), SECDED_SINDROME_VALOR);
}
