/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "cuadratura.h"

int cuadratura_comprueba(uintptr_t base)
{
    return CUADRATURA_REG(base, CUADRATURA_ID_OFS) == CUADRATURA_ID ? 0 : -1;
}

uint32_t cuadratura_pos_valor(uintptr_t base)
{
    return CUADRATURA_REG(base, CUADRATURA_POS_OFS);
}

uint32_t cuadratura_estado_sentido(uintptr_t base)
{
    return CUADRATURA_CAMPO(CUADRATURA_REG(base, CUADRATURA_ESTADO_OFS), CUADRATURA_ESTADO_SENTIDO);
}

uint32_t cuadratura_estado_err(uintptr_t base)
{
    return CUADRATURA_CAMPO(CUADRATURA_REG(base, CUADRATURA_ESTADO_OFS), CUADRATURA_ESTADO_ERR);
}

uint32_t cuadratura_estado_desb(uintptr_t base)
{
    return CUADRATURA_CAMPO(CUADRATURA_REG(base, CUADRATURA_ESTADO_OFS), CUADRATURA_ESTADO_DESB);
}

void cuadratura_borra_estado_desb(uintptr_t base)
{
    CUADRATURA_REG(base, CUADRATURA_ESTADO_OFS) = CUADRATURA_ESTADO_DESB_MSK;
}

uint32_t cuadratura_estado_ocupacion(uintptr_t base)
{
    return CUADRATURA_CAMPO(CUADRATURA_REG(base, CUADRATURA_ESTADO_OFS), CUADRATURA_ESTADO_OCUPACION);
}
