/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "horner.h"

int horner_comprueba(uintptr_t base)
{
    return HORNER_REG(base, HORNER_ID_OFS) == HORNER_ID ? 0 : -1;
}

uint32_t horner_forma_etapas(uintptr_t base)
{
    return HORNER_CAMPO(HORNER_REG(base, HORNER_FORMA_OFS), HORNER_FORMA_ETAPAS);
}

uint32_t horner_forma_f(uintptr_t base)
{
    return HORNER_CAMPO(HORNER_REG(base, HORNER_FORMA_OFS), HORNER_FORMA_F);
}

uint32_t horner_c0_valor(uintptr_t base)
{
    return HORNER_CAMPO(HORNER_REG(base, HORNER_C0_OFS), HORNER_C0_VALOR);
}

void horner_pon_c0_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER_REG(base, HORNER_C0_OFS);   /* un w1c a 1 se borraría */
    HORNER_REG(base, HORNER_C0_OFS) = (r & ~HORNER_C0_VALOR_MSK) | HORNER_PON(HORNER_C0_VALOR, v);
}

uint32_t horner_c1_valor(uintptr_t base)
{
    return HORNER_CAMPO(HORNER_REG(base, HORNER_C1_OFS), HORNER_C1_VALOR);
}

void horner_pon_c1_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER_REG(base, HORNER_C1_OFS);   /* un w1c a 1 se borraría */
    HORNER_REG(base, HORNER_C1_OFS) = (r & ~HORNER_C1_VALOR_MSK) | HORNER_PON(HORNER_C1_VALOR, v);
}

uint32_t horner_c2_valor(uintptr_t base)
{
    return HORNER_CAMPO(HORNER_REG(base, HORNER_C2_OFS), HORNER_C2_VALOR);
}

void horner_pon_c2_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER_REG(base, HORNER_C2_OFS);   /* un w1c a 1 se borraría */
    HORNER_REG(base, HORNER_C2_OFS) = (r & ~HORNER_C2_VALOR_MSK) | HORNER_PON(HORNER_C2_VALOR, v);
}

uint32_t horner_c3_valor(uintptr_t base)
{
    return HORNER_CAMPO(HORNER_REG(base, HORNER_C3_OFS), HORNER_C3_VALOR);
}

void horner_pon_c3_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER_REG(base, HORNER_C3_OFS);   /* un w1c a 1 se borraría */
    HORNER_REG(base, HORNER_C3_OFS) = (r & ~HORNER_C3_VALOR_MSK) | HORNER_PON(HORNER_C3_VALOR, v);
}

uint32_t horner_c4_valor(uintptr_t base)
{
    return HORNER_CAMPO(HORNER_REG(base, HORNER_C4_OFS), HORNER_C4_VALOR);
}

void horner_pon_c4_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HORNER_REG(base, HORNER_C4_OFS);   /* un w1c a 1 se borraría */
    HORNER_REG(base, HORNER_C4_OFS) = (r & ~HORNER_C4_VALOR_MSK) | HORNER_PON(HORNER_C4_VALOR, v);
}

uint32_t horner_estado_ocupacion(uintptr_t base)
{
    return HORNER_CAMPO(HORNER_REG(base, HORNER_ESTADO_OFS), HORNER_ESTADO_OCUPACION);
}
