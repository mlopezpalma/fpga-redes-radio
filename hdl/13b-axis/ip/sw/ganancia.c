/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "ganancia.h"

int ganancia_comprueba(uintptr_t base)
{
    return GANANCIA_REG(base, GANANCIA_ID_OFS) == GANANCIA_ID ? 0 : -1;
}

uint32_t ganancia_ganancia_valor(uintptr_t base)
{
    return GANANCIA_CAMPO(GANANCIA_REG(base, GANANCIA_GANANCIA_OFS), GANANCIA_GANANCIA_VALOR);
}

void ganancia_pon_ganancia_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = GANANCIA_REG(base, GANANCIA_GANANCIA_OFS);   /* un w1c a 1 se borraría */
    GANANCIA_REG(base, GANANCIA_GANANCIA_OFS) = (r & ~GANANCIA_GANANCIA_VALOR_MSK) | GANANCIA_PON(GANANCIA_GANANCIA_VALOR, v);
}
