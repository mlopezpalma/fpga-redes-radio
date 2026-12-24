/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "complementario.h"

int complementario_comprueba(uintptr_t base)
{
    return COMPLEMENTARIO_REG(base, COMPLEMENTARIO_ID_OFS) == COMPLEMENTARIO_ID ? 0 : -1;
}

uint32_t complementario_b0_valor(uintptr_t base)
{
    return COMPLEMENTARIO_CAMPO(COMPLEMENTARIO_REG(base, COMPLEMENTARIO_B0_OFS), COMPLEMENTARIO_B0_VALOR);
}

void complementario_pon_b0_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = COMPLEMENTARIO_REG(base, COMPLEMENTARIO_B0_OFS);   /* un w1c a 1 se borraría */
    COMPLEMENTARIO_REG(base, COMPLEMENTARIO_B0_OFS) = (r & ~COMPLEMENTARIO_B0_VALOR_MSK) | COMPLEMENTARIO_PON(COMPLEMENTARIO_B0_VALOR, v);
}

uint32_t complementario_estado_ocupacion(uintptr_t base)
{
    return COMPLEMENTARIO_CAMPO(COMPLEMENTARIO_REG(base, COMPLEMENTARIO_ESTADO_OFS), COMPLEMENTARIO_ESTADO_OCUPACION);
}

uint32_t complementario_estado_desb(uintptr_t base)
{
    return COMPLEMENTARIO_CAMPO(COMPLEMENTARIO_REG(base, COMPLEMENTARIO_ESTADO_OFS), COMPLEMENTARIO_ESTADO_DESB);
}

void complementario_borra_estado_desb(uintptr_t base)
{
    COMPLEMENTARIO_REG(base, COMPLEMENTARIO_ESTADO_OFS) = COMPLEMENTARIO_ESTADO_DESB_MSK;
}
