/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "gardner.h"

int gardner_comprueba(uintptr_t base)
{
    return GARDNER_REG(base, GARDNER_ID_OFS) == GARDNER_ID ? 0 : -1;
}

uint32_t gardner_err_valor(uintptr_t base)
{
    return GARDNER_REG(base, GARDNER_ERR_OFS);
}

uint32_t gardner_paso_valor(uintptr_t base)
{
    return GARDNER_CAMPO(GARDNER_REG(base, GARDNER_PASO_OFS), GARDNER_PASO_VALOR);
}

uint32_t gardner_estado_ocupacion(uintptr_t base)
{
    return GARDNER_CAMPO(GARDNER_REG(base, GARDNER_ESTADO_OFS), GARDNER_ESTADO_OCUPACION);
}

uint32_t gardner_estado_desb(uintptr_t base)
{
    return GARDNER_CAMPO(GARDNER_REG(base, GARDNER_ESTADO_OFS), GARDNER_ESTADO_DESB);
}

void gardner_borra_estado_desb(uintptr_t base)
{
    GARDNER_REG(base, GARDNER_ESTADO_OFS) = GARDNER_ESTADO_DESB_MSK;
}
