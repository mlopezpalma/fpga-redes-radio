/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "producto_q.h"

int producto_q_comprueba(uintptr_t base)
{
    return PRODUCTO_Q_REG(base, PRODUCTO_Q_ID_OFS) == PRODUCTO_Q_ID ? 0 : -1;
}

uint32_t producto_q_ctrl_en(uintptr_t base)
{
    return PRODUCTO_Q_CAMPO(PRODUCTO_Q_REG(base, PRODUCTO_Q_CTRL_OFS), PRODUCTO_Q_CTRL_EN);
}

void producto_q_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = PRODUCTO_Q_REG(base, PRODUCTO_Q_CTRL_OFS);   /* un w1c a 1 se borraría */
    PRODUCTO_Q_REG(base, PRODUCTO_Q_CTRL_OFS) = (r & ~PRODUCTO_Q_CTRL_EN_MSK) | PRODUCTO_Q_PON(PRODUCTO_Q_CTRL_EN, v);
}

uint32_t producto_q_forma_w(uintptr_t base)
{
    return PRODUCTO_Q_CAMPO(PRODUCTO_Q_REG(base, PRODUCTO_Q_FORMA_OFS), PRODUCTO_Q_FORMA_W);
}

uint32_t producto_q_forma_f(uintptr_t base)
{
    return PRODUCTO_Q_CAMPO(PRODUCTO_Q_REG(base, PRODUCTO_Q_FORMA_OFS), PRODUCTO_Q_FORMA_F);
}

uint32_t producto_q_a_valor(uintptr_t base)
{
    return PRODUCTO_Q_CAMPO(PRODUCTO_Q_REG(base, PRODUCTO_Q_A_OFS), PRODUCTO_Q_A_VALOR);
}

void producto_q_pon_a_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PRODUCTO_Q_REG(base, PRODUCTO_Q_A_OFS);   /* un w1c a 1 se borraría */
    PRODUCTO_Q_REG(base, PRODUCTO_Q_A_OFS) = (r & ~PRODUCTO_Q_A_VALOR_MSK) | PRODUCTO_Q_PON(PRODUCTO_Q_A_VALOR, v);
}

uint32_t producto_q_b_valor(uintptr_t base)
{
    return PRODUCTO_Q_CAMPO(PRODUCTO_Q_REG(base, PRODUCTO_Q_B_OFS), PRODUCTO_Q_B_VALOR);
}

void producto_q_pon_b_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PRODUCTO_Q_REG(base, PRODUCTO_Q_B_OFS);   /* un w1c a 1 se borraría */
    PRODUCTO_Q_REG(base, PRODUCTO_Q_B_OFS) = (r & ~PRODUCTO_Q_B_VALOR_MSK) | PRODUCTO_Q_PON(PRODUCTO_Q_B_VALOR, v);
}

uint32_t producto_q_y_valor(uintptr_t base)
{
    return PRODUCTO_Q_CAMPO(PRODUCTO_Q_REG(base, PRODUCTO_Q_Y_OFS), PRODUCTO_Q_Y_VALOR);
}
