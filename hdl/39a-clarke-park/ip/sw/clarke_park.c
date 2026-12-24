/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "clarke_park.h"

int clarke_park_comprueba(uintptr_t base)
{
    return CLARKE_PARK_REG(base, CLARKE_PARK_ID_OFS) == CLARKE_PARK_ID ? 0 : -1;
}

uint32_t clarke_park_estado_ocupacion(uintptr_t base)
{
    return CLARKE_PARK_CAMPO(CLARKE_PARK_REG(base, CLARKE_PARK_ESTADO_OFS), CLARKE_PARK_ESTADO_OCUPACION);
}

uint32_t clarke_park_estado_desb(uintptr_t base)
{
    return CLARKE_PARK_CAMPO(CLARKE_PARK_REG(base, CLARKE_PARK_ESTADO_OFS), CLARKE_PARK_ESTADO_DESB);
}

void clarke_park_borra_estado_desb(uintptr_t base)
{
    CLARKE_PARK_REG(base, CLARKE_PARK_ESTADO_OFS) = CLARKE_PARK_ESTADO_DESB_MSK;
}
