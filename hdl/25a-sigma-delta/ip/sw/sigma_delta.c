/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "sigma_delta.h"

int sigma_delta_comprueba(uintptr_t base)
{
    return SIGMA_DELTA_REG(base, SIGMA_DELTA_ID_OFS) == SIGMA_DELTA_ID ? 0 : -1;
}

uint32_t sigma_delta_ctrl_en(uintptr_t base)
{
    return SIGMA_DELTA_CAMPO(SIGMA_DELTA_REG(base, SIGMA_DELTA_CTRL_OFS), SIGMA_DELTA_CTRL_EN);
}

void sigma_delta_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = SIGMA_DELTA_REG(base, SIGMA_DELTA_CTRL_OFS);   /* un w1c a 1 se borraría */
    SIGMA_DELTA_REG(base, SIGMA_DELTA_CTRL_OFS) = (r & ~SIGMA_DELTA_CTRL_EN_MSK) | SIGMA_DELTA_PON(SIGMA_DELTA_CTRL_EN, v);
}

uint32_t sigma_delta_muestra_valor(uintptr_t base)
{
    return SIGMA_DELTA_CAMPO(SIGMA_DELTA_REG(base, SIGMA_DELTA_MUESTRA_OFS), SIGMA_DELTA_MUESTRA_VALOR);
}

void sigma_delta_pon_muestra_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = SIGMA_DELTA_REG(base, SIGMA_DELTA_MUESTRA_OFS);   /* un w1c a 1 se borraría */
    SIGMA_DELTA_REG(base, SIGMA_DELTA_MUESTRA_OFS) = (r & ~SIGMA_DELTA_MUESTRA_VALOR_MSK) | SIGMA_DELTA_PON(SIGMA_DELTA_MUESTRA_VALOR, v);
}

uint32_t sigma_delta_orden_valor(uintptr_t base)
{
    return SIGMA_DELTA_CAMPO(SIGMA_DELTA_REG(base, SIGMA_DELTA_ORDEN_OFS), SIGMA_DELTA_ORDEN_VALOR);
}
