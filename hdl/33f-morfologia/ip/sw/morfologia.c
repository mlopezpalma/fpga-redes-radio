/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "morfologia.h"

int morfologia_comprueba(uintptr_t base)
{
    return MORFOLOGIA_REG(base, MORFOLOGIA_ID_OFS) == MORFOLOGIA_ID ? 0 : -1;
}

uint32_t morfologia_ancho_valor(uintptr_t base)
{
    return MORFOLOGIA_CAMPO(MORFOLOGIA_REG(base, MORFOLOGIA_ANCHO_OFS), MORFOLOGIA_ANCHO_VALOR);
}

uint32_t morfologia_ctrl_modo(uintptr_t base)
{
    return MORFOLOGIA_CAMPO(MORFOLOGIA_REG(base, MORFOLOGIA_CTRL_OFS), MORFOLOGIA_CTRL_MODO);
}

void morfologia_pon_ctrl_modo(uintptr_t base, uint32_t v)
{
    uint32_t r = MORFOLOGIA_REG(base, MORFOLOGIA_CTRL_OFS);   /* un w1c a 1 se borraría */
    MORFOLOGIA_REG(base, MORFOLOGIA_CTRL_OFS) = (r & ~MORFOLOGIA_CTRL_MODO_MSK) | MORFOLOGIA_PON(MORFOLOGIA_CTRL_MODO, v);
}

uint32_t morfologia_umbral_valor(uintptr_t base)
{
    return MORFOLOGIA_CAMPO(MORFOLOGIA_REG(base, MORFOLOGIA_UMBRAL_OFS), MORFOLOGIA_UMBRAL_VALOR);
}

void morfologia_pon_umbral_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = MORFOLOGIA_REG(base, MORFOLOGIA_UMBRAL_OFS);   /* un w1c a 1 se borraría */
    MORFOLOGIA_REG(base, MORFOLOGIA_UMBRAL_OFS) = (r & ~MORFOLOGIA_UMBRAL_VALOR_MSK) | MORFOLOGIA_PON(MORFOLOGIA_UMBRAL_VALOR, v);
}

uint32_t morfologia_estado_ocupacion(uintptr_t base)
{
    return MORFOLOGIA_CAMPO(MORFOLOGIA_REG(base, MORFOLOGIA_ESTADO_OFS), MORFOLOGIA_ESTADO_OCUPACION);
}
