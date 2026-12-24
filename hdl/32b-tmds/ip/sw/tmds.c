/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "tmds.h"

int tmds_comprueba(uintptr_t base)
{
    return TMDS_REG(base, TMDS_ID_OFS) == TMDS_ID ? 0 : -1;
}

uint32_t tmds_ctrl_en(uintptr_t base)
{
    return TMDS_CAMPO(TMDS_REG(base, TMDS_CTRL_OFS), TMDS_CTRL_EN);
}

void tmds_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = TMDS_REG(base, TMDS_CTRL_OFS);   /* un w1c a 1 se borraría */
    TMDS_REG(base, TMDS_CTRL_OFS) = (r & ~TMDS_CTRL_EN_MSK) | TMDS_PON(TMDS_CTRL_EN, v);
}
