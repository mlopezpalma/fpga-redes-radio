/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "am_envolvente.h"

int am_envolvente_comprueba(uintptr_t base)
{
    return AM_ENVOLVENTE_REG(base, AM_ENVOLVENTE_ID_OFS) == AM_ENVOLVENTE_ID ? 0 : -1;
}

uint32_t am_envolvente_estado_ocupacion(uintptr_t base)
{
    return AM_ENVOLVENTE_CAMPO(AM_ENVOLVENTE_REG(base, AM_ENVOLVENTE_ESTADO_OFS), AM_ENVOLVENTE_ESTADO_OCUPACION);
}

uint32_t am_envolvente_estado_desb(uintptr_t base)
{
    return AM_ENVOLVENTE_CAMPO(AM_ENVOLVENTE_REG(base, AM_ENVOLVENTE_ESTADO_OFS), AM_ENVOLVENTE_ESTADO_DESB);
}

void am_envolvente_borra_estado_desb(uintptr_t base)
{
    AM_ENVOLVENTE_REG(base, AM_ENVOLVENTE_ESTADO_OFS) = AM_ENVOLVENTE_ESTADO_DESB_MSK;
}
