/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "bnn.h"

int bnn_comprueba(uintptr_t base)
{
    return BNN_REG(base, BNN_ID_OFS) == BNN_ID ? 0 : -1;
}

uint32_t bnn_forma_n0(uintptr_t base)
{
    return BNN_CAMPO(BNN_REG(base, BNN_FORMA_OFS), BNN_FORMA_N0);
}

uint32_t bnn_forma_n1(uintptr_t base)
{
    return BNN_CAMPO(BNN_REG(base, BNN_FORMA_OFS), BNN_FORMA_N1);
}

uint32_t bnn_forma_n2(uintptr_t base)
{
    return BNN_CAMPO(BNN_REG(base, BNN_FORMA_OFS), BNN_FORMA_N2);
}

uint32_t bnn_ctrl_irq_en(uintptr_t base)
{
    return BNN_CAMPO(BNN_REG(base, BNN_CTRL_OFS), BNN_CTRL_IRQ_EN);
}

void bnn_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = BNN_REG(base, BNN_CTRL_OFS);   /* un w1c a 1 se borraría */
    BNN_REG(base, BNN_CTRL_OFS) = (r & ~BNN_CTRL_IRQ_EN_MSK) | BNN_PON(BNN_CTRL_IRQ_EN, v);
}

uint32_t bnn_estado_res(uintptr_t base)
{
    return BNN_CAMPO(BNN_REG(base, BNN_ESTADO_OFS), BNN_ESTADO_RES);
}

void bnn_borra_estado_res(uintptr_t base)
{
    BNN_REG(base, BNN_ESTADO_OFS) = BNN_ESTADO_RES_MSK;
}

uint32_t bnn_estado_desb(uintptr_t base)
{
    return BNN_CAMPO(BNN_REG(base, BNN_ESTADO_OFS), BNN_ESTADO_DESB);
}

void bnn_borra_estado_desb(uintptr_t base)
{
    BNN_REG(base, BNN_ESTADO_OFS) = BNN_ESTADO_DESB_MSK;
}

uint32_t bnn_estado_listo(uintptr_t base)
{
    return BNN_CAMPO(BNN_REG(base, BNN_ESTADO_OFS), BNN_ESTADO_LISTO);
}

uint32_t bnn_ocupacion_valor(uintptr_t base)
{
    return BNN_CAMPO(BNN_REG(base, BNN_OCUPACION_OFS), BNN_OCUPACION_VALOR);
}
