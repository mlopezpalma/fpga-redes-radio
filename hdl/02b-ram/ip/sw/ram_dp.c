/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "ram_dp.h"

int ram_dp_comprueba(uintptr_t base)
{
    return RAM_DP_REG(base, RAM_DP_ID_OFS) == RAM_DP_ID ? 0 : -1;
}

uint32_t ram_dp_palabras_valor(uintptr_t base)
{
    return RAM_DP_CAMPO(RAM_DP_REG(base, RAM_DP_PALABRAS_OFS), RAM_DP_PALABRAS_VALOR);
}

uint32_t ram_dp_estado_ocupacion(uintptr_t base)
{
    return RAM_DP_CAMPO(RAM_DP_REG(base, RAM_DP_ESTADO_OFS), RAM_DP_ESTADO_OCUPACION);
}
