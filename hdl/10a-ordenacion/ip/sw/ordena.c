/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "ordena.h"

int ordena_comprueba(uintptr_t base)
{
    return ORDENA_REG(base, ORDENA_ID_OFS) == ORDENA_ID ? 0 : -1;
}

uint32_t ordena_forma_n(uintptr_t base)
{
    return ORDENA_CAMPO(ORDENA_REG(base, ORDENA_FORMA_OFS), ORDENA_FORMA_N);
}

uint32_t ordena_forma_w(uintptr_t base)
{
    return ORDENA_CAMPO(ORDENA_REG(base, ORDENA_FORMA_OFS), ORDENA_FORMA_W);
}
