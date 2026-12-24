/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "fifo_sinc.h"

int fifo_sinc_comprueba(uintptr_t base)
{
    return FIFO_SINC_REG(base, FIFO_SINC_ID_OFS) == FIFO_SINC_ID ? 0 : -1;
}

uint32_t fifo_sinc_profundidad_valor(uintptr_t base)
{
    return FIFO_SINC_CAMPO(FIFO_SINC_REG(base, FIFO_SINC_PROFUNDIDAD_OFS), FIFO_SINC_PROFUNDIDAD_VALOR);
}

uint32_t fifo_sinc_ocupacion_valor(uintptr_t base)
{
    return FIFO_SINC_CAMPO(FIFO_SINC_REG(base, FIFO_SINC_OCUPACION_OFS), FIFO_SINC_OCUPACION_VALOR);
}

uint32_t fifo_sinc_estado_vacia(uintptr_t base)
{
    return FIFO_SINC_CAMPO(FIFO_SINC_REG(base, FIFO_SINC_ESTADO_OFS), FIFO_SINC_ESTADO_VACIA);
}

uint32_t fifo_sinc_estado_llena(uintptr_t base)
{
    return FIFO_SINC_CAMPO(FIFO_SINC_REG(base, FIFO_SINC_ESTADO_OFS), FIFO_SINC_ESTADO_LLENA);
}

uint32_t fifo_sinc_estado_salida(uintptr_t base)
{
    return FIFO_SINC_CAMPO(FIFO_SINC_REG(base, FIFO_SINC_ESTADO_OFS), FIFO_SINC_ESTADO_SALIDA);
}
