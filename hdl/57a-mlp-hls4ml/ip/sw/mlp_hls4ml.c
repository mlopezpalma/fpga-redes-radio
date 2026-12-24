/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "mlp_hls4ml.h"

int mlp_hls4ml_comprueba(uintptr_t base)
{
    return MLP_HLS4ML_REG(base, MLP_HLS4ML_ID_OFS) == MLP_HLS4ML_ID ? 0 : -1;
}

uint32_t mlp_hls4ml_forma_bz(uintptr_t base)
{
    return MLP_HLS4ML_CAMPO(MLP_HLS4ML_REG(base, MLP_HLS4ML_FORMA_OFS), MLP_HLS4ML_FORMA_BZ);
}

uint32_t mlp_hls4ml_ctrl_irq_en(uintptr_t base)
{
    return MLP_HLS4ML_CAMPO(MLP_HLS4ML_REG(base, MLP_HLS4ML_CTRL_OFS), MLP_HLS4ML_CTRL_IRQ_EN);
}

void mlp_hls4ml_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = MLP_HLS4ML_REG(base, MLP_HLS4ML_CTRL_OFS);   /* un w1c a 1 se borraría */
    MLP_HLS4ML_REG(base, MLP_HLS4ML_CTRL_OFS) = (r & ~MLP_HLS4ML_CTRL_IRQ_EN_MSK) | MLP_HLS4ML_PON(MLP_HLS4ML_CTRL_IRQ_EN, v);
}

uint32_t mlp_hls4ml_estado_res(uintptr_t base)
{
    return MLP_HLS4ML_CAMPO(MLP_HLS4ML_REG(base, MLP_HLS4ML_ESTADO_OFS), MLP_HLS4ML_ESTADO_RES);
}

void mlp_hls4ml_borra_estado_res(uintptr_t base)
{
    MLP_HLS4ML_REG(base, MLP_HLS4ML_ESTADO_OFS) = MLP_HLS4ML_ESTADO_RES_MSK;
}

uint32_t mlp_hls4ml_estado_desb(uintptr_t base)
{
    return MLP_HLS4ML_CAMPO(MLP_HLS4ML_REG(base, MLP_HLS4ML_ESTADO_OFS), MLP_HLS4ML_ESTADO_DESB);
}

void mlp_hls4ml_borra_estado_desb(uintptr_t base)
{
    MLP_HLS4ML_REG(base, MLP_HLS4ML_ESTADO_OFS) = MLP_HLS4ML_ESTADO_DESB_MSK;
}

uint32_t mlp_hls4ml_ocupacion_valor(uintptr_t base)
{
    return MLP_HLS4ML_CAMPO(MLP_HLS4ML_REG(base, MLP_HLS4ML_OCUPACION_OFS), MLP_HLS4ML_OCUPACION_VALOR);
}
