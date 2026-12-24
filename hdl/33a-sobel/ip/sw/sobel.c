/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "sobel.h"

int sobel_comprueba(uintptr_t base)
{
    return SOBEL_REG(base, SOBEL_ID_OFS) == SOBEL_ID ? 0 : -1;
}

uint32_t sobel_ancho_valor(uintptr_t base)
{
    return SOBEL_CAMPO(SOBEL_REG(base, SOBEL_ANCHO_OFS), SOBEL_ANCHO_VALOR);
}

uint32_t sobel_estado_ocupacion(uintptr_t base)
{
    return SOBEL_CAMPO(SOBEL_REG(base, SOBEL_ESTADO_OFS), SOBEL_ESTADO_OCUPACION);
}
