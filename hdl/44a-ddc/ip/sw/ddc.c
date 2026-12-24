/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "ddc.h"

int ddc_comprueba(uintptr_t base)
{
    return DDC_REG(base, DDC_ID_OFS) == DDC_ID ? 0 : -1;
}

uint32_t ddc_fcw_valor(uintptr_t base)
{
    return DDC_REG(base, DDC_FCW_OFS);
}

void ddc_pon_fcw_valor(uintptr_t base, uint32_t v)
{
    DDC_REG(base, DDC_FCW_OFS) = v;
}

uint32_t ddc_estado_ocupacion(uintptr_t base)
{
    return DDC_CAMPO(DDC_REG(base, DDC_ESTADO_OFS), DDC_ESTADO_OCUPACION);
}

uint32_t ddc_estado_desb(uintptr_t base)
{
    return DDC_CAMPO(DDC_REG(base, DDC_ESTADO_OFS), DDC_ESTADO_DESB);
}

void ddc_borra_estado_desb(uintptr_t base)
{
    DDC_REG(base, DDC_ESTADO_OFS) = DDC_ESTADO_DESB_MSK;
}
