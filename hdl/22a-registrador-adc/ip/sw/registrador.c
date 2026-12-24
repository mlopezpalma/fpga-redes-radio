/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "registrador.h"

int registrador_comprueba(uintptr_t base)
{
    return REGISTRADOR_REG(base, REGISTRADOR_ID_OFS) == REGISTRADOR_ID ? 0 : -1;
}

uint32_t registrador_ctrl_en(uintptr_t base)
{
    return REGISTRADOR_CAMPO(REGISTRADOR_REG(base, REGISTRADOR_CTRL_OFS), REGISTRADOR_CTRL_EN);
}

void registrador_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = REGISTRADOR_REG(base, REGISTRADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    REGISTRADOR_REG(base, REGISTRADOR_CTRL_OFS) = (r & ~REGISTRADOR_CTRL_EN_MSK) | REGISTRADOR_PON(REGISTRADOR_CTRL_EN, v);
}

uint32_t registrador_ctrl_patron(uintptr_t base)
{
    return REGISTRADOR_CAMPO(REGISTRADOR_REG(base, REGISTRADOR_CTRL_OFS), REGISTRADOR_CTRL_PATRON);
}

void registrador_pon_ctrl_patron(uintptr_t base, uint32_t v)
{
    uint32_t r = REGISTRADOR_REG(base, REGISTRADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    REGISTRADOR_REG(base, REGISTRADOR_CTRL_OFS) = (r & ~REGISTRADOR_CTRL_PATRON_MSK) | REGISTRADOR_PON(REGISTRADOR_CTRL_PATRON, v);
}

uint32_t registrador_ctrl_irq_en(uintptr_t base)
{
    return REGISTRADOR_CAMPO(REGISTRADOR_REG(base, REGISTRADOR_CTRL_OFS), REGISTRADOR_CTRL_IRQ_EN);
}

void registrador_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = REGISTRADOR_REG(base, REGISTRADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    REGISTRADOR_REG(base, REGISTRADOR_CTRL_OFS) = (r & ~REGISTRADOR_CTRL_IRQ_EN_MSK) | REGISTRADOR_PON(REGISTRADOR_CTRL_IRQ_EN, v);
}

uint32_t registrador_divisor_valor(uintptr_t base)
{
    return REGISTRADOR_CAMPO(REGISTRADOR_REG(base, REGISTRADOR_DIVISOR_OFS), REGISTRADOR_DIVISOR_VALOR);
}

void registrador_pon_divisor_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = REGISTRADOR_REG(base, REGISTRADOR_DIVISOR_OFS);   /* un w1c a 1 se borraría */
    REGISTRADOR_REG(base, REGISTRADOR_DIVISOR_OFS) = (r & ~REGISTRADOR_DIVISOR_VALOR_MSK) | REGISTRADOR_PON(REGISTRADOR_DIVISOR_VALOR, v);
}

uint32_t registrador_periodo_valor(uintptr_t base)
{
    return REGISTRADOR_CAMPO(REGISTRADOR_REG(base, REGISTRADOR_PERIODO_OFS), REGISTRADOR_PERIODO_VALOR);
}

void registrador_pon_periodo_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = REGISTRADOR_REG(base, REGISTRADOR_PERIODO_OFS);   /* un w1c a 1 se borraría */
    REGISTRADOR_REG(base, REGISTRADOR_PERIODO_OFS) = (r & ~REGISTRADOR_PERIODO_VALOR_MSK) | REGISTRADOR_PON(REGISTRADOR_PERIODO_VALOR, v);
}

uint32_t registrador_longitud_valor(uintptr_t base)
{
    return REGISTRADOR_CAMPO(REGISTRADOR_REG(base, REGISTRADOR_LONGITUD_OFS), REGISTRADOR_LONGITUD_VALOR);
}

void registrador_pon_longitud_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = REGISTRADOR_REG(base, REGISTRADOR_LONGITUD_OFS);   /* un w1c a 1 se borraría */
    REGISTRADOR_REG(base, REGISTRADOR_LONGITUD_OFS) = (r & ~REGISTRADOR_LONGITUD_VALOR_MSK) | REGISTRADOR_PON(REGISTRADOR_LONGITUD_VALOR, v);
}

uint32_t registrador_estado_perdida(uintptr_t base)
{
    return REGISTRADOR_CAMPO(REGISTRADOR_REG(base, REGISTRADOR_ESTADO_OFS), REGISTRADOR_ESTADO_PERDIDA);
}

void registrador_borra_estado_perdida(uintptr_t base)
{
    REGISTRADOR_REG(base, REGISTRADOR_ESTADO_OFS) = REGISTRADOR_ESTADO_PERDIDA_MSK;
}

uint32_t registrador_muestras_valor(uintptr_t base)
{
    return REGISTRADOR_REG(base, REGISTRADOR_MUESTRAS_OFS);
}

uint32_t registrador_perdidas_valor(uintptr_t base)
{
    return REGISTRADOR_REG(base, REGISTRADOR_PERDIDAS_OFS);
}
