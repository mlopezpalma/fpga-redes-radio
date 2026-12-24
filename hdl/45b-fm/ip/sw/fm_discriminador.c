/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "fm_discriminador.h"

int fm_discriminador_comprueba(uintptr_t base)
{
    return FM_DISCRIMINADOR_REG(base, FM_DISCRIMINADOR_ID_OFS) == FM_DISCRIMINADOR_ID ? 0 : -1;
}

uint32_t fm_discriminador_estado_ocupacion(uintptr_t base)
{
    return FM_DISCRIMINADOR_CAMPO(FM_DISCRIMINADOR_REG(base, FM_DISCRIMINADOR_ESTADO_OFS), FM_DISCRIMINADOR_ESTADO_OCUPACION);
}

uint32_t fm_discriminador_estado_desb(uintptr_t base)
{
    return FM_DISCRIMINADOR_CAMPO(FM_DISCRIMINADOR_REG(base, FM_DISCRIMINADOR_ESTADO_OFS), FM_DISCRIMINADOR_ESTADO_DESB);
}

void fm_discriminador_borra_estado_desb(uintptr_t base)
{
    FM_DISCRIMINADOR_REG(base, FM_DISCRIMINADOR_ESTADO_OFS) = FM_DISCRIMINADOR_ESTADO_DESB_MSK;
}
