/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "ganancia_q.h"

int ganancia_q_comprueba(uintptr_t base)
{
    return GANANCIA_Q_REG(base, GANANCIA_Q_ID_OFS) == GANANCIA_Q_ID ? 0 : -1;
}

uint32_t ganancia_q_ctrl_modo(uintptr_t base)
{
    return GANANCIA_Q_CAMPO(GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS), GANANCIA_Q_CTRL_MODO);
}

void ganancia_q_pon_ctrl_modo(uintptr_t base, uint32_t v)
{
    uint32_t r = GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS);   /* un w1c a 1 se borraría */
    GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS) = (r & ~GANANCIA_Q_CTRL_MODO_MSK) | GANANCIA_Q_PON(GANANCIA_Q_CTRL_MODO, v);
}

uint32_t ganancia_q_ctrl_sat(uintptr_t base)
{
    return GANANCIA_Q_CAMPO(GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS), GANANCIA_Q_CTRL_SAT);
}

void ganancia_q_pon_ctrl_sat(uintptr_t base, uint32_t v)
{
    uint32_t r = GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS);   /* un w1c a 1 se borraría */
    GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS) = (r & ~GANANCIA_Q_CTRL_SAT_MSK) | GANANCIA_Q_PON(GANANCIA_Q_CTRL_SAT, v);
}

uint32_t ganancia_q_ctrl_irq_en(uintptr_t base)
{
    return GANANCIA_Q_CAMPO(GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS), GANANCIA_Q_CTRL_IRQ_EN);
}

void ganancia_q_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS);   /* un w1c a 1 se borraría */
    GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS) = (r & ~GANANCIA_Q_CTRL_IRQ_EN_MSK) | GANANCIA_Q_PON(GANANCIA_Q_CTRL_IRQ_EN, v);
}

uint32_t ganancia_q_b_valor(uintptr_t base)
{
    return GANANCIA_Q_CAMPO(GANANCIA_Q_REG(base, GANANCIA_Q_B_OFS), GANANCIA_Q_B_VALOR);
}

void ganancia_q_pon_b_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = GANANCIA_Q_REG(base, GANANCIA_Q_B_OFS);   /* un w1c a 1 se borraría */
    GANANCIA_Q_REG(base, GANANCIA_Q_B_OFS) = (r & ~GANANCIA_Q_B_VALOR_MSK) | GANANCIA_Q_PON(GANANCIA_Q_B_VALOR, v);
}

uint32_t ganancia_q_estado_desb(uintptr_t base)
{
    return GANANCIA_Q_CAMPO(GANANCIA_Q_REG(base, GANANCIA_Q_ESTADO_OFS), GANANCIA_Q_ESTADO_DESB);
}

void ganancia_q_borra_estado_desb(uintptr_t base)
{
    GANANCIA_Q_REG(base, GANANCIA_Q_ESTADO_OFS) = GANANCIA_Q_ESTADO_DESB_MSK;
}

uint32_t ganancia_q_estado_ocupacion(uintptr_t base)
{
    return GANANCIA_Q_CAMPO(GANANCIA_Q_REG(base, GANANCIA_Q_ESTADO_OFS), GANANCIA_Q_ESTADO_OCUPACION);
}
