/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "nco_dither.h"

int nco_dither_comprueba(uintptr_t base)
{
    return NCO_DITHER_REG(base, NCO_DITHER_ID_OFS) == NCO_DITHER_ID ? 0 : -1;
}

uint32_t nco_dither_ctrl_en(uintptr_t base)
{
    return NCO_DITHER_CAMPO(NCO_DITHER_REG(base, NCO_DITHER_CTRL_OFS), NCO_DITHER_CTRL_EN);
}

void nco_dither_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = NCO_DITHER_REG(base, NCO_DITHER_CTRL_OFS);   /* un w1c a 1 se borraría */
    NCO_DITHER_REG(base, NCO_DITHER_CTRL_OFS) = (r & ~NCO_DITHER_CTRL_EN_MSK) | NCO_DITHER_PON(NCO_DITHER_CTRL_EN, v);
}

uint32_t nco_dither_fcw_valor(uintptr_t base)
{
    return NCO_DITHER_REG(base, NCO_DITHER_FCW_OFS);
}

void nco_dither_pon_fcw_valor(uintptr_t base, uint32_t v)
{
    NCO_DITHER_REG(base, NCO_DITHER_FCW_OFS) = v;
}
