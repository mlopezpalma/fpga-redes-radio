/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "sdram.h"

int sdram_comprueba(uintptr_t base)
{
    return SDRAM_REG(base, SDRAM_ID_OFS) == SDRAM_ID ? 0 : -1;
}

uint32_t sdram_estado_iniciada(uintptr_t base)
{
    return SDRAM_CAMPO(SDRAM_REG(base, SDRAM_ESTADO_OFS), SDRAM_ESTADO_INICIADA);
}

uint32_t sdram_estado_desb(uintptr_t base)
{
    return SDRAM_CAMPO(SDRAM_REG(base, SDRAM_ESTADO_OFS), SDRAM_ESTADO_DESB);
}

void sdram_borra_estado_desb(uintptr_t base)
{
    SDRAM_REG(base, SDRAM_ESTADO_OFS) = SDRAM_ESTADO_DESB_MSK;
}

uint32_t sdram_estado_ocupacion(uintptr_t base)
{
    return SDRAM_CAMPO(SDRAM_REG(base, SDRAM_ESTADO_OFS), SDRAM_ESTADO_OCUPACION);
}
