/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "horner2.h"

int horner2_comprueba(uintptr_t base)
{
    return HORNER2_REG(base, HORNER2_ID_OFS) == HORNER2_ID ? 0 : -1;
}

uint32_t horner2_forma_etapas(uintptr_t base)
{
    return HORNER2_CAMPO(HORNER2_REG(base, HORNER2_FORMA_OFS), HORNER2_FORMA_ETAPAS);
}

uint32_t horner2_forma_f(uintptr_t base)
{
    return HORNER2_CAMPO(HORNER2_REG(base, HORNER2_FORMA_OFS), HORNER2_FORMA_F);
}

uint32_t horner2_c0_valor(uintptr_t base)
{
    return HORNER2_CAMPO(HORNER2_REG(base, HORNER2_C0_OFS), HORNER2_C0_VALOR);
}

void horner2_pon_c0_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER2_REG(base, HORNER2_C0_OFS);   /* un w1c a 1 se borraría */
    HORNER2_REG(base, HORNER2_C0_OFS) = (r & ~HORNER2_C0_VALOR_MSK) | HORNER2_PON(HORNER2_C0_VALOR, v);
}

uint32_t horner2_c1_valor(uintptr_t base)
{
    return HORNER2_CAMPO(HORNER2_REG(base, HORNER2_C1_OFS), HORNER2_C1_VALOR);
}

void horner2_pon_c1_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER2_REG(base, HORNER2_C1_OFS);   /* un w1c a 1 se borraría */
    HORNER2_REG(base, HORNER2_C1_OFS) = (r & ~HORNER2_C1_VALOR_MSK) | HORNER2_PON(HORNER2_C1_VALOR, v);
}

uint32_t horner2_c2_valor(uintptr_t base)
{
    return HORNER2_CAMPO(HORNER2_REG(base, HORNER2_C2_OFS), HORNER2_C2_VALOR);
}

void horner2_pon_c2_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER2_REG(base, HORNER2_C2_OFS);   /* un w1c a 1 se borraría */
    HORNER2_REG(base, HORNER2_C2_OFS) = (r & ~HORNER2_C2_VALOR_MSK) | HORNER2_PON(HORNER2_C2_VALOR, v);
}

uint32_t horner2_c3_valor(uintptr_t base)
{
    return HORNER2_CAMPO(HORNER2_REG(base, HORNER2_C3_OFS), HORNER2_C3_VALOR);
}

void horner2_pon_c3_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER2_REG(base, HORNER2_C3_OFS);   /* un w1c a 1 se borraría */
    HORNER2_REG(base, HORNER2_C3_OFS) = (r & ~HORNER2_C3_VALOR_MSK) | HORNER2_PON(HORNER2_C3_VALOR, v);
}

uint32_t horner2_c4_valor(uintptr_t base)
{
    return HORNER2_CAMPO(HORNER2_REG(base, HORNER2_C4_OFS), HORNER2_C4_VALOR);
}

void horner2_pon_c4_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER2_REG(base, HORNER2_C4_OFS);   /* un w1c a 1 se borraría */
    HORNER2_REG(base, HORNER2_C4_OFS) = (r & ~HORNER2_C4_VALOR_MSK) | HORNER2_PON(HORNER2_C4_VALOR, v);
}

uint32_t horner2_estado_ocupacion(uintptr_t base)
{
    return HORNER2_CAMPO(HORNER2_REG(base, HORNER2_ESTADO_OFS), HORNER2_ESTADO_OCUPACION);
}
