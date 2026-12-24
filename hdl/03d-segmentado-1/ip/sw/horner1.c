/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "horner1.h"

int horner1_comprueba(uintptr_t base)
{
    return HORNER1_REG(base, HORNER1_ID_OFS) == HORNER1_ID ? 0 : -1;
}

uint32_t horner1_forma_etapas(uintptr_t base)
{
    return HORNER1_CAMPO(HORNER1_REG(base, HORNER1_FORMA_OFS), HORNER1_FORMA_ETAPAS);
}

uint32_t horner1_forma_f(uintptr_t base)
{
    return HORNER1_CAMPO(HORNER1_REG(base, HORNER1_FORMA_OFS), HORNER1_FORMA_F);
}

uint32_t horner1_c0_valor(uintptr_t base)
{
    return HORNER1_CAMPO(HORNER1_REG(base, HORNER1_C0_OFS), HORNER1_C0_VALOR);
}

void horner1_pon_c0_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER1_REG(base, HORNER1_C0_OFS);   /* un w1c a 1 se borraría */
    HORNER1_REG(base, HORNER1_C0_OFS) = (r & ~HORNER1_C0_VALOR_MSK) | HORNER1_PON(HORNER1_C0_VALOR, v);
}

uint32_t horner1_c1_valor(uintptr_t base)
{
    return HORNER1_CAMPO(HORNER1_REG(base, HORNER1_C1_OFS), HORNER1_C1_VALOR);
}

void horner1_pon_c1_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER1_REG(base, HORNER1_C1_OFS);   /* un w1c a 1 se borraría */
    HORNER1_REG(base, HORNER1_C1_OFS) = (r & ~HORNER1_C1_VALOR_MSK) | HORNER1_PON(HORNER1_C1_VALOR, v);
}

uint32_t horner1_c2_valor(uintptr_t base)
{
    return HORNER1_CAMPO(HORNER1_REG(base, HORNER1_C2_OFS), HORNER1_C2_VALOR);
}

void horner1_pon_c2_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER1_REG(base, HORNER1_C2_OFS);   /* un w1c a 1 se borraría */
    HORNER1_REG(base, HORNER1_C2_OFS) = (r & ~HORNER1_C2_VALOR_MSK) | HORNER1_PON(HORNER1_C2_VALOR, v);
}

uint32_t horner1_c3_valor(uintptr_t base)
{
    return HORNER1_CAMPO(HORNER1_REG(base, HORNER1_C3_OFS), HORNER1_C3_VALOR);
}

void horner1_pon_c3_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER1_REG(base, HORNER1_C3_OFS);   /* un w1c a 1 se borraría */
    HORNER1_REG(base, HORNER1_C3_OFS) = (r & ~HORNER1_C3_VALOR_MSK) | HORNER1_PON(HORNER1_C3_VALOR, v);
}

uint32_t horner1_c4_valor(uintptr_t base)
{
    return HORNER1_CAMPO(HORNER1_REG(base, HORNER1_C4_OFS), HORNER1_C4_VALOR);
}

void horner1_pon_c4_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER1_REG(base, HORNER1_C4_OFS);   /* un w1c a 1 se borraría */
    HORNER1_REG(base, HORNER1_C4_OFS) = (r & ~HORNER1_C4_VALOR_MSK) | HORNER1_PON(HORNER1_C4_VALOR, v);
}

uint32_t horner1_estado_ocupacion(uintptr_t base)
{
    return HORNER1_CAMPO(HORNER1_REG(base, HORNER1_ESTADO_OFS), HORNER1_ESTADO_OCUPACION);
}
