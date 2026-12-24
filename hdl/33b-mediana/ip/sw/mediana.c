/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "mediana.h"

int mediana_comprueba(uintptr_t base)
{
    return MEDIANA_REG(base, MEDIANA_ID_OFS) == MEDIANA_ID ? 0 : -1;
}

uint32_t mediana_ancho_valor(uintptr_t base)
{
    return MEDIANA_CAMPO(MEDIANA_REG(base, MEDIANA_ANCHO_OFS), MEDIANA_ANCHO_VALOR);
}

uint32_t mediana_estado_ocupacion(uintptr_t base)
{
    return MEDIANA_CAMPO(MEDIANA_REG(base, MEDIANA_ESTADO_OFS), MEDIANA_ESTADO_OCUPACION);
}
