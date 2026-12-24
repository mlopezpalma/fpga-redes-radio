/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "ordena_chisel.h"

int ordena_chisel_comprueba(uintptr_t base)
{
    return ORDENA_CHISEL_REG(base, ORDENA_CHISEL_ID_OFS) == ORDENA_CHISEL_ID ? 0 : -1;
}

uint32_t ordena_chisel_forma_n(uintptr_t base)
{
    return ORDENA_CHISEL_CAMPO(ORDENA_CHISEL_REG(base, ORDENA_CHISEL_FORMA_OFS), ORDENA_CHISEL_FORMA_N);
}

uint32_t ordena_chisel_forma_w(uintptr_t base)
{
    return ORDENA_CHISEL_CAMPO(ORDENA_CHISEL_REG(base, ORDENA_CHISEL_FORMA_OFS), ORDENA_CHISEL_FORMA_W);
}
