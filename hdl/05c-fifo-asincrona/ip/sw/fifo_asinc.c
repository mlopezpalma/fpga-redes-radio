/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "fifo_asinc.h"

int fifo_asinc_comprueba(uintptr_t base)
{
    return FIFO_ASINC_REG(base, FIFO_ASINC_ID_OFS) == FIFO_ASINC_ID ? 0 : -1;
}

uint32_t fifo_asinc_profundidad_valor(uintptr_t base)
{
    return FIFO_ASINC_CAMPO(FIFO_ASINC_REG(base, FIFO_ASINC_PROFUNDIDAD_OFS), FIFO_ASINC_PROFUNDIDAD_VALOR);
}

uint32_t fifo_asinc_estado_llena(uintptr_t base)
{
    return FIFO_ASINC_CAMPO(FIFO_ASINC_REG(base, FIFO_ASINC_ESTADO_OFS), FIFO_ASINC_ESTADO_LLENA);
}

uint32_t fifo_asinc_estado_vacia(uintptr_t base)
{
    return FIFO_ASINC_CAMPO(FIFO_ASINC_REG(base, FIFO_ASINC_ESTADO_OFS), FIFO_ASINC_ESTADO_VACIA);
}
