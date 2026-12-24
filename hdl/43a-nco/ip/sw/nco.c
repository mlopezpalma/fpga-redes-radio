/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "nco.h"

int nco_comprueba(uintptr_t base)
{
    return NCO_REG(base, NCO_ID_OFS) == NCO_ID ? 0 : -1;
}

uint32_t nco_ctrl_en(uintptr_t base)
{
    return NCO_CAMPO(NCO_REG(base, NCO_CTRL_OFS), NCO_CTRL_EN);
}

void nco_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = NCO_REG(base, NCO_CTRL_OFS);   /* un w1c a 1 se borraría */
    NCO_REG(base, NCO_CTRL_OFS) = (r & ~NCO_CTRL_EN_MSK) | NCO_PON(NCO_CTRL_EN, v);
}

uint32_t nco_fcw_valor(uintptr_t base)
{
    return NCO_REG(base, NCO_FCW_OFS);
}

void nco_pon_fcw_valor(uintptr_t base, uint32_t v)
{
    NCO_REG(base, NCO_FCW_OFS) = v;
}
