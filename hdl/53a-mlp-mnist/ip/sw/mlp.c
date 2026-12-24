/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "mlp.h"

int mlp_comprueba(uintptr_t base)
{
    return MLP_REG(base, MLP_ID_OFS) == MLP_ID ? 0 : -1;
}

uint32_t mlp_forma_n0(uintptr_t base)
{
    return MLP_CAMPO(MLP_REG(base, MLP_FORMA_OFS), MLP_FORMA_N0);
}

uint32_t mlp_forma_n1(uintptr_t base)
{
    return MLP_CAMPO(MLP_REG(base, MLP_FORMA_OFS), MLP_FORMA_N1);
}

uint32_t mlp_forma_n2(uintptr_t base)
{
    return MLP_CAMPO(MLP_REG(base, MLP_FORMA_OFS), MLP_FORMA_N2);
}

uint32_t mlp_ctrl_irq_en(uintptr_t base)
{
    return MLP_CAMPO(MLP_REG(base, MLP_CTRL_OFS), MLP_CTRL_IRQ_EN);
}

void mlp_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = MLP_REG(base, MLP_CTRL_OFS);   /* un w1c a 1 se borraría */
    MLP_REG(base, MLP_CTRL_OFS) = (r & ~MLP_CTRL_IRQ_EN_MSK) | MLP_PON(MLP_CTRL_IRQ_EN, v);
}

uint32_t mlp_estado_res(uintptr_t base)
{
    return MLP_CAMPO(MLP_REG(base, MLP_ESTADO_OFS), MLP_ESTADO_RES);
}

void mlp_borra_estado_res(uintptr_t base)
{
    MLP_REG(base, MLP_ESTADO_OFS) = MLP_ESTADO_RES_MSK;
}

uint32_t mlp_estado_desb(uintptr_t base)
{
    return MLP_CAMPO(MLP_REG(base, MLP_ESTADO_OFS), MLP_ESTADO_DESB);
}

void mlp_borra_estado_desb(uintptr_t base)
{
    MLP_REG(base, MLP_ESTADO_OFS) = MLP_ESTADO_DESB_MSK;
}

uint32_t mlp_estado_listo(uintptr_t base)
{
    return MLP_CAMPO(MLP_REG(base, MLP_ESTADO_OFS), MLP_ESTADO_LISTO);
}

uint32_t mlp_ocupacion_valor(uintptr_t base)
{
    return MLP_CAMPO(MLP_REG(base, MLP_OCUPACION_OFS), MLP_OCUPACION_VALOR);
}
