/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "contador.h"

int contador_comprueba(uintptr_t base)
{
    return CONTADOR_REG(base, CONTADOR_ID_OFS) == CONTADOR_ID ? 0 : -1;
}

uint32_t contador_ctrl_en(uintptr_t base)
{
    return CONTADOR_CAMPO(CONTADOR_REG(base, CONTADOR_CTRL_OFS), CONTADOR_CTRL_EN);
}

void contador_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = CONTADOR_REG(base, CONTADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    CONTADOR_REG(base, CONTADOR_CTRL_OFS) = (r & ~CONTADOR_CTRL_EN_MSK) | CONTADOR_PON(CONTADOR_CTRL_EN, v);
}

uint32_t contador_estado_alto(uintptr_t base)
{
    return CONTADOR_CAMPO(CONTADOR_REG(base, CONTADOR_ESTADO_OFS), CONTADOR_ESTADO_ALTO);
}
