/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "suma_ventana.h"

int suma_ventana_comprueba(uintptr_t base)
{
    return SUMA_VENTANA_REG(base, SUMA_VENTANA_ID_OFS) == SUMA_VENTANA_ID ? 0 : -1;
}

uint32_t suma_ventana_forma_w(uintptr_t base)
{
    return SUMA_VENTANA_CAMPO(SUMA_VENTANA_REG(base, SUMA_VENTANA_FORMA_OFS), SUMA_VENTANA_FORMA_W);
}

uint32_t suma_ventana_forma_n(uintptr_t base)
{
    return SUMA_VENTANA_CAMPO(SUMA_VENTANA_REG(base, SUMA_VENTANA_FORMA_OFS), SUMA_VENTANA_FORMA_N);
}

uint32_t suma_ventana_forma_arq(uintptr_t base)
{
    return SUMA_VENTANA_CAMPO(SUMA_VENTANA_REG(base, SUMA_VENTANA_FORMA_OFS), SUMA_VENTANA_FORMA_ARQ);
}
