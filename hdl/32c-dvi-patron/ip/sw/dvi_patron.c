/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "dvi_patron.h"

int dvi_patron_comprueba(uintptr_t base)
{
    return DVI_PATRON_REG(base, DVI_PATRON_ID_OFS) == DVI_PATRON_ID ? 0 : -1;
}

uint32_t dvi_patron_ctrl_en(uintptr_t base)
{
    return DVI_PATRON_CAMPO(DVI_PATRON_REG(base, DVI_PATRON_CTRL_OFS), DVI_PATRON_CTRL_EN);
}

void dvi_patron_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = DVI_PATRON_REG(base, DVI_PATRON_CTRL_OFS);   /* un w1c a 1 se borraría */
    DVI_PATRON_REG(base, DVI_PATRON_CTRL_OFS) = (r & ~DVI_PATRON_CTRL_EN_MSK) | DVI_PATRON_PON(DVI_PATRON_CTRL_EN, v);
}

uint32_t dvi_patron_patron_valor(uintptr_t base)
{
    return DVI_PATRON_CAMPO(DVI_PATRON_REG(base, DVI_PATRON_PATRON_OFS), DVI_PATRON_PATRON_VALOR);
}

void dvi_patron_pon_patron_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = DVI_PATRON_REG(base, DVI_PATRON_PATRON_OFS);   /* un w1c a 1 se borraría */
    DVI_PATRON_REG(base, DVI_PATRON_PATRON_OFS) = (r & ~DVI_PATRON_PATRON_VALOR_MSK) | DVI_PATRON_PON(DVI_PATRON_PATRON_VALOR, v);
}
