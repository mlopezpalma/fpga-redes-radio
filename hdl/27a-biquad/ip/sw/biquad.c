/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "biquad.h"

int biquad_comprueba(uintptr_t base)
{
    return BIQUAD_REG(base, BIQUAD_ID_OFS) == BIQUAD_ID ? 0 : -1;
}

uint32_t biquad_ctrl_modo(uintptr_t base)
{
    return BIQUAD_CAMPO(BIQUAD_REG(base, BIQUAD_CTRL_OFS), BIQUAD_CTRL_MODO);
}

void biquad_pon_ctrl_modo(uintptr_t base, uint32_t v)
{
    uint32_t r = BIQUAD_REG(base, BIQUAD_CTRL_OFS);   /* un w1c a 1 se borraría */
    BIQUAD_REG(base, BIQUAD_CTRL_OFS) = (r & ~BIQUAD_CTRL_MODO_MSK) | BIQUAD_PON(BIQUAD_CTRL_MODO, v);
}

uint32_t biquad_ctrl_re(uintptr_t base)
{
    return BIQUAD_CAMPO(BIQUAD_REG(base, BIQUAD_CTRL_OFS), BIQUAD_CTRL_RE);
}

void biquad_pon_ctrl_re(uintptr_t base, uint32_t v)
{
    uint32_t r = BIQUAD_REG(base, BIQUAD_CTRL_OFS);   /* un w1c a 1 se borraría */
    BIQUAD_REG(base, BIQUAD_CTRL_OFS) = (r & ~BIQUAD_CTRL_RE_MSK) | BIQUAD_PON(BIQUAD_CTRL_RE, v);
}

uint32_t biquad_ctrl_sat(uintptr_t base)
{
    return BIQUAD_CAMPO(BIQUAD_REG(base, BIQUAD_CTRL_OFS), BIQUAD_CTRL_SAT);
}

void biquad_pon_ctrl_sat(uintptr_t base, uint32_t v)
{
    uint32_t r = BIQUAD_REG(base, BIQUAD_CTRL_OFS);   /* un w1c a 1 se borraría */
    BIQUAD_REG(base, BIQUAD_CTRL_OFS) = (r & ~BIQUAD_CTRL_SAT_MSK) | BIQUAD_PON(BIQUAD_CTRL_SAT, v);
}

uint32_t biquad_ctrl_irq_en(uintptr_t base)
{
    return BIQUAD_CAMPO(BIQUAD_REG(base, BIQUAD_CTRL_OFS), BIQUAD_CTRL_IRQ_EN);
}

void biquad_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = BIQUAD_REG(base, BIQUAD_CTRL_OFS);   /* un w1c a 1 se borraría */
    BIQUAD_REG(base, BIQUAD_CTRL_OFS) = (r & ~BIQUAD_CTRL_IRQ_EN_MSK) | BIQUAD_PON(BIQUAD_CTRL_IRQ_EN, v);
}

uint32_t biquad_estado_desb(uintptr_t base)
{
    return BIQUAD_CAMPO(BIQUAD_REG(base, BIQUAD_ESTADO_OFS), BIQUAD_ESTADO_DESB);
}

void biquad_borra_estado_desb(uintptr_t base)
{
    BIQUAD_REG(base, BIQUAD_ESTADO_OFS) = BIQUAD_ESTADO_DESB_MSK;
}

uint32_t biquad_b0_valor(uintptr_t base)
{
    return BIQUAD_CAMPO(BIQUAD_REG(base, BIQUAD_B0_OFS), BIQUAD_B0_VALOR);
}

void biquad_pon_b0_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = BIQUAD_REG(base, BIQUAD_B0_OFS);   /* un w1c a 1 se borraría */
    BIQUAD_REG(base, BIQUAD_B0_OFS) = (r & ~BIQUAD_B0_VALOR_MSK) | BIQUAD_PON(BIQUAD_B0_VALOR, v);
}

uint32_t biquad_b1_valor(uintptr_t base)
{
    return BIQUAD_CAMPO(BIQUAD_REG(base, BIQUAD_B1_OFS), BIQUAD_B1_VALOR);
}

void biquad_pon_b1_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = BIQUAD_REG(base, BIQUAD_B1_OFS);   /* un w1c a 1 se borraría */
    BIQUAD_REG(base, BIQUAD_B1_OFS) = (r & ~BIQUAD_B1_VALOR_MSK) | BIQUAD_PON(BIQUAD_B1_VALOR, v);
}

uint32_t biquad_b2_valor(uintptr_t base)
{
    return BIQUAD_CAMPO(BIQUAD_REG(base, BIQUAD_B2_OFS), BIQUAD_B2_VALOR);
}

void biquad_pon_b2_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = BIQUAD_REG(base, BIQUAD_B2_OFS);   /* un w1c a 1 se borraría */
    BIQUAD_REG(base, BIQUAD_B2_OFS) = (r & ~BIQUAD_B2_VALOR_MSK) | BIQUAD_PON(BIQUAD_B2_VALOR, v);
}

uint32_t biquad_a1_valor(uintptr_t base)
{
    return BIQUAD_CAMPO(BIQUAD_REG(base, BIQUAD_A1_OFS), BIQUAD_A1_VALOR);
}

void biquad_pon_a1_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = BIQUAD_REG(base, BIQUAD_A1_OFS);   /* un w1c a 1 se borraría */
    BIQUAD_REG(base, BIQUAD_A1_OFS) = (r & ~BIQUAD_A1_VALOR_MSK) | BIQUAD_PON(BIQUAD_A1_VALOR, v);
}

uint32_t biquad_a2_valor(uintptr_t base)
{
    return BIQUAD_CAMPO(BIQUAD_REG(base, BIQUAD_A2_OFS), BIQUAD_A2_VALOR);
}

void biquad_pon_a2_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = BIQUAD_REG(base, BIQUAD_A2_OFS);   /* un w1c a 1 se borraría */
    BIQUAD_REG(base, BIQUAD_A2_OFS) = (r & ~BIQUAD_A2_VALOR_MSK) | BIQUAD_PON(BIQUAD_A2_VALOR, v);
}
