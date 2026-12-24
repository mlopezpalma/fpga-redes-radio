/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "cordic.h"

int cordic_comprueba(uintptr_t base)
{
    return CORDIC_REG(base, CORDIC_ID_OFS) == CORDIC_ID ? 0 : -1;
}

uint32_t cordic_etapas_valor(uintptr_t base)
{
    return CORDIC_CAMPO(CORDIC_REG(base, CORDIC_ETAPAS_OFS), CORDIC_ETAPAS_VALOR);
}

uint32_t cordic_estado_ocupacion(uintptr_t base)
{
    return CORDIC_CAMPO(CORDIC_REG(base, CORDIC_ESTADO_OFS), CORDIC_ESTADO_OCUPACION);
}

uint32_t cordic_estado_desb(uintptr_t base)
{
    return CORDIC_CAMPO(CORDIC_REG(base, CORDIC_ESTADO_OFS), CORDIC_ESTADO_DESB);
}

void cordic_borra_estado_desb(uintptr_t base)
{
    CORDIC_REG(base, CORDIC_ESTADO_OFS) = CORDIC_ESTADO_DESB_MSK;
}
