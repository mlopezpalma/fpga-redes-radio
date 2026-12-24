/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "karplus.h"

int karplus_comprueba(uintptr_t base)
{
    return KARPLUS_REG(base, KARPLUS_ID_OFS) == KARPLUS_ID ? 0 : -1;
}

uint32_t karplus_periodo_valor(uintptr_t base)
{
    return KARPLUS_CAMPO(KARPLUS_REG(base, KARPLUS_PERIODO_OFS), KARPLUS_PERIODO_VALOR);
}

void karplus_pon_periodo_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = KARPLUS_REG(base, KARPLUS_PERIODO_OFS);   /* un w1c a 1 se borraría */
    KARPLUS_REG(base, KARPLUS_PERIODO_OFS) = (r & ~KARPLUS_PERIODO_VALOR_MSK) | KARPLUS_PON(KARPLUS_PERIODO_VALOR, v);
}

uint32_t karplus_amort_valor(uintptr_t base)
{
    return KARPLUS_CAMPO(KARPLUS_REG(base, KARPLUS_AMORT_OFS), KARPLUS_AMORT_VALOR);
}

void karplus_pon_amort_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = KARPLUS_REG(base, KARPLUS_AMORT_OFS);   /* un w1c a 1 se borraría */
    KARPLUS_REG(base, KARPLUS_AMORT_OFS) = (r & ~KARPLUS_AMORT_VALOR_MSK) | KARPLUS_PON(KARPLUS_AMORT_VALOR, v);
}

uint32_t karplus_estado_ocupacion(uintptr_t base)
{
    return KARPLUS_CAMPO(KARPLUS_REG(base, KARPLUS_ESTADO_OFS), KARPLUS_ESTADO_OCUPACION);
}
