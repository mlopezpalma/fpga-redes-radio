/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "ordena_myhdl.h"

int ordena_myhdl_comprueba(uintptr_t base)
{
    return ORDENA_MYHDL_REG(base, ORDENA_MYHDL_ID_OFS) == ORDENA_MYHDL_ID ? 0 : -1;
}

uint32_t ordena_myhdl_forma_n(uintptr_t base)
{
    return ORDENA_MYHDL_CAMPO(ORDENA_MYHDL_REG(base, ORDENA_MYHDL_FORMA_OFS), ORDENA_MYHDL_FORMA_N);
}

uint32_t ordena_myhdl_forma_w(uintptr_t base)
{
    return ORDENA_MYHDL_CAMPO(ORDENA_MYHDL_REG(base, ORDENA_MYHDL_FORMA_OFS), ORDENA_MYHDL_FORMA_W);
}
