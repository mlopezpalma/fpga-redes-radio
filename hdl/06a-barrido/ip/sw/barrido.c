/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "barrido.h"

int barrido_comprueba(uintptr_t base)
{
    return BARRIDO_REG(base, BARRIDO_ID_OFS) == BARRIDO_ID ? 0 : -1;
}

uint32_t barrido_ctrl_en(uintptr_t base)
{
    return BARRIDO_CAMPO(BARRIDO_REG(base, BARRIDO_CTRL_OFS), BARRIDO_CTRL_EN);
}

void barrido_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = BARRIDO_REG(base, BARRIDO_CTRL_OFS);   /* un w1c a 1 se borraría */
    BARRIDO_REG(base, BARRIDO_CTRL_OFS) = (r & ~BARRIDO_CTRL_EN_MSK) | BARRIDO_PON(BARRIDO_CTRL_EN, v);
}

uint32_t barrido_estado_led(uintptr_t base)
{
    return BARRIDO_CAMPO(BARRIDO_REG(base, BARRIDO_ESTADO_OFS), BARRIDO_ESTADO_LED);
}

uint32_t barrido_estado_pausa(uintptr_t base)
{
    return BARRIDO_CAMPO(BARRIDO_REG(base, BARRIDO_ESTADO_OFS), BARRIDO_ESTADO_PAUSA);
}
