/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "costas.h"

int costas_comprueba(uintptr_t base)
{
    return COSTAS_REG(base, COSTAS_ID_OFS) == COSTAS_ID ? 0 : -1;
}

uint32_t costas_ctrl_en(uintptr_t base)
{
    return COSTAS_CAMPO(COSTAS_REG(base, COSTAS_CTRL_OFS), COSTAS_CTRL_EN);
}

void costas_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = COSTAS_REG(base, COSTAS_CTRL_OFS);   /* un w1c a 1 se borraría */
    COSTAS_REG(base, COSTAS_CTRL_OFS) = (r & ~COSTAS_CTRL_EN_MSK) | COSTAS_PON(COSTAS_CTRL_EN, v);
}

uint32_t costas_ctrl_qpsk(uintptr_t base)
{
    return COSTAS_CAMPO(COSTAS_REG(base, COSTAS_CTRL_OFS), COSTAS_CTRL_QPSK);
}

void costas_pon_ctrl_qpsk(uintptr_t base, uint32_t v)
{
    uint32_t r = COSTAS_REG(base, COSTAS_CTRL_OFS);   /* un w1c a 1 se borraría */
    COSTAS_REG(base, COSTAS_CTRL_OFS) = (r & ~COSTAS_CTRL_QPSK_MSK) | COSTAS_PON(COSTAS_CTRL_QPSK, v);
}

uint32_t costas_fcw0_valor(uintptr_t base)
{
    return COSTAS_REG(base, COSTAS_FCW0_OFS);
}

void costas_pon_fcw0_valor(uintptr_t base, uint32_t v)
{
    COSTAS_REG(base, COSTAS_FCW0_OFS) = v;
}

uint32_t costas_frec_valor(uintptr_t base)
{
    return COSTAS_REG(base, COSTAS_FREC_OFS);
}
