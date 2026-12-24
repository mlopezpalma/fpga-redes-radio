/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "poli_dec.h"

int poli_dec_comprueba(uintptr_t base)
{
    return POLI_DEC_REG(base, POLI_DEC_ID_OFS) == POLI_DEC_ID ? 0 : -1;
}

uint32_t poli_dec_forma_tomas(uintptr_t base)
{
    return POLI_DEC_CAMPO(POLI_DEC_REG(base, POLI_DEC_FORMA_OFS), POLI_DEC_FORMA_TOMAS);
}

uint32_t poli_dec_forma_d(uintptr_t base)
{
    return POLI_DEC_CAMPO(POLI_DEC_REG(base, POLI_DEC_FORMA_OFS), POLI_DEC_FORMA_D);
}

uint32_t poli_dec_estado_ocupacion(uintptr_t base)
{
    return POLI_DEC_CAMPO(POLI_DEC_REG(base, POLI_DEC_ESTADO_OFS), POLI_DEC_ESTADO_OCUPACION);
}
