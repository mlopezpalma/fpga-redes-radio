/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "eco.h"

int eco_comprueba(uintptr_t base)
{
    return ECO_REG(base, ECO_ID_OFS) == ECO_ID ? 0 : -1;
}

uint32_t eco_retardo_valor(uintptr_t base)
{
    return ECO_CAMPO(ECO_REG(base, ECO_RETARDO_OFS), ECO_RETARDO_VALOR);
}

void eco_pon_retardo_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = ECO_REG(base, ECO_RETARDO_OFS);   /* un w1c a 1 se borraría */
    ECO_REG(base, ECO_RETARDO_OFS) = (r & ~ECO_RETARDO_VALOR_MSK) | ECO_PON(ECO_RETARDO_VALOR, v);
}

uint32_t eco_ganancia_valor(uintptr_t base)
{
    return ECO_CAMPO(ECO_REG(base, ECO_GANANCIA_OFS), ECO_GANANCIA_VALOR);
}

void eco_pon_ganancia_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = ECO_REG(base, ECO_GANANCIA_OFS);   /* un w1c a 1 se borraría */
    ECO_REG(base, ECO_GANANCIA_OFS) = (r & ~ECO_GANANCIA_VALOR_MSK) | ECO_PON(ECO_GANANCIA_VALOR, v);
}

uint32_t eco_estado_ocupacion(uintptr_t base)
{
    return ECO_CAMPO(ECO_REG(base, ECO_ESTADO_OFS), ECO_ESTADO_OCUPACION);
}
