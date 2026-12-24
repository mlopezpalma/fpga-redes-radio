/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "ordena_spinal.h"

int ordena_spinal_comprueba(uintptr_t base)
{
    return ORDENA_SPINAL_REG(base, ORDENA_SPINAL_ID_OFS) == ORDENA_SPINAL_ID ? 0 : -1;
}

uint32_t ordena_spinal_forma_n(uintptr_t base)
{
    return ORDENA_SPINAL_CAMPO(ORDENA_SPINAL_REG(base, ORDENA_SPINAL_FORMA_OFS), ORDENA_SPINAL_FORMA_N);
}

uint32_t ordena_spinal_forma_w(uintptr_t base)
{
    return ORDENA_SPINAL_CAMPO(ORDENA_SPINAL_REG(base, ORDENA_SPINAL_FORMA_OFS), ORDENA_SPINAL_FORMA_W);
}
