/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "fir.h"

int fir_comprueba(uintptr_t base)
{
    return FIR_REG(base, FIR_ID_OFS) == FIR_ID ? 0 : -1;
}

uint32_t fir_tomas_valor(uintptr_t base)
{
    return FIR_CAMPO(FIR_REG(base, FIR_TOMAS_OFS), FIR_TOMAS_VALOR);
}

uint32_t fir_estado_ocupacion(uintptr_t base)
{
    return FIR_CAMPO(FIR_REG(base, FIR_ESTADO_OFS), FIR_ESTADO_OCUPACION);
}
