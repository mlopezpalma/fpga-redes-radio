/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "arbitro.h"

int arbitro_comprueba(uintptr_t base)
{
    return ARBITRO_REG(base, ARBITRO_ID_OFS) == ARBITRO_ID ? 0 : -1;
}

uint32_t arbitro_ctrl_en(uintptr_t base)
{
    return ARBITRO_CAMPO(ARBITRO_REG(base, ARBITRO_CTRL_OFS), ARBITRO_CTRL_EN);
}

void arbitro_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = ARBITRO_REG(base, ARBITRO_CTRL_OFS);   /* un w1c a 1 se borraría */
    ARBITRO_REG(base, ARBITRO_CTRL_OFS) = (r & ~ARBITRO_CTRL_EN_MSK) | ARBITRO_PON(ARBITRO_CTRL_EN, v);
}

uint32_t arbitro_forma_n(uintptr_t base)
{
    return ARBITRO_CAMPO(ARBITRO_REG(base, ARBITRO_FORMA_OFS), ARBITRO_FORMA_N);
}

uint32_t arbitro_estado_gnt(uintptr_t base)
{
    return ARBITRO_CAMPO(ARBITRO_REG(base, ARBITRO_ESTADO_OFS), ARBITRO_ESTADO_GNT);
}
