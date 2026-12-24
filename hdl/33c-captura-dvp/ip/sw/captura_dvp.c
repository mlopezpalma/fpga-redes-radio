/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "captura_dvp.h"

int captura_dvp_comprueba(uintptr_t base)
{
    return CAPTURA_DVP_REG(base, CAPTURA_DVP_ID_OFS) == CAPTURA_DVP_ID ? 0 : -1;
}

uint32_t captura_dvp_estado_ocupacion(uintptr_t base)
{
    return CAPTURA_DVP_CAMPO(CAPTURA_DVP_REG(base, CAPTURA_DVP_ESTADO_OFS), CAPTURA_DVP_ESTADO_OCUPACION);
}
