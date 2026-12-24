/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "desplaza.h"

int desplaza_comprueba(uintptr_t base)
{
    return DESPLAZA_REG(base, DESPLAZA_ID_OFS) == DESPLAZA_ID ? 0 : -1;
}

uint32_t desplaza_ctrl_en(uintptr_t base)
{
    return DESPLAZA_CAMPO(DESPLAZA_REG(base, DESPLAZA_CTRL_OFS), DESPLAZA_CTRL_EN);
}

void desplaza_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = DESPLAZA_REG(base, DESPLAZA_CTRL_OFS);   /* un w1c a 1 se borraría */
    DESPLAZA_REG(base, DESPLAZA_CTRL_OFS) = (r & ~DESPLAZA_CTRL_EN_MSK) | DESPLAZA_PON(DESPLAZA_CTRL_EN, v);
}

uint32_t desplaza_x_valor(uintptr_t base)
{
    return DESPLAZA_CAMPO(DESPLAZA_REG(base, DESPLAZA_X_OFS), DESPLAZA_X_VALOR);
}

void desplaza_pon_x_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = DESPLAZA_REG(base, DESPLAZA_X_OFS);   /* un w1c a 1 se borraría */
    DESPLAZA_REG(base, DESPLAZA_X_OFS) = (r & ~DESPLAZA_X_VALOR_MSK) | DESPLAZA_PON(DESPLAZA_X_VALOR, v);
}

uint32_t desplaza_y_valor(uintptr_t base)
{
    return DESPLAZA_CAMPO(DESPLAZA_REG(base, DESPLAZA_Y_OFS), DESPLAZA_Y_VALOR);
}
