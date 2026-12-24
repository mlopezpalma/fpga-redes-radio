/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "prbs.h"

int prbs_comprueba(uintptr_t base)
{
    return PRBS_REG(base, PRBS_ID_OFS) == PRBS_ID ? 0 : -1;
}

uint32_t prbs_ctrl_en(uintptr_t base)
{
    return PRBS_CAMPO(PRBS_REG(base, PRBS_CTRL_OFS), PRBS_CTRL_EN);
}

void prbs_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = PRBS_REG(base, PRBS_CTRL_OFS);   /* un w1c a 1 se borraría */
    PRBS_REG(base, PRBS_CTRL_OFS) = (r & ~PRBS_CTRL_EN_MSK) | PRBS_PON(PRBS_CTRL_EN, v);
}

void prbs_dispara_ctrl_inyecta(uintptr_t base)
{
    PRBS_REG(base, PRBS_CTRL_OFS) = PRBS_CTRL_INYECTA_MSK;
}

uint32_t prbs_errores_valor(uintptr_t base)
{
    return PRBS_REG(base, PRBS_ERRORES_OFS);
}
