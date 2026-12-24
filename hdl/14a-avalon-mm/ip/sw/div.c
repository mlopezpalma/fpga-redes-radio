/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "div.h"

int div_comprueba(uintptr_t base)
{
    return DIV_REG(base, DIV_ID_OFS) == DIV_ID ? 0 : -1;
}

uint32_t div_estado_ocupado(uintptr_t base)
{
    return DIV_CAMPO(DIV_REG(base, DIV_ESTADO_OFS), DIV_ESTADO_OCUPADO);
}

uint32_t div_estado_por_cero(uintptr_t base)
{
    return DIV_CAMPO(DIV_REG(base, DIV_ESTADO_OFS), DIV_ESTADO_POR_CERO);
}

uint32_t div_dividendo_valor(uintptr_t base)
{
    return DIV_REG(base, DIV_DIVIDENDO_OFS);
}

void div_pon_dividendo_valor(uintptr_t base, uint32_t v)
{
    DIV_REG(base, DIV_DIVIDENDO_OFS) = v;
}

uint32_t div_divisor_valor(uintptr_t base)
{
    return DIV_REG(base, DIV_DIVISOR_OFS);
}

void div_pon_divisor_valor(uintptr_t base, uint32_t v)
{
    DIV_REG(base, DIV_DIVISOR_OFS) = v;
}

uint32_t div_cociente_valor(uintptr_t base)
{
    return DIV_REG(base, DIV_COCIENTE_OFS);
}

uint32_t div_resto_valor(uintptr_t base)
{
    return DIV_REG(base, DIV_RESTO_OFS);
}
