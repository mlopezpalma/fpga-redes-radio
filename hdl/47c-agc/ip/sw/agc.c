/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "agc.h"

int agc_comprueba(uintptr_t base)
{
    return AGC_REG(base, AGC_ID_OFS) == AGC_ID ? 0 : -1;
}

uint32_t agc_ctrl_en(uintptr_t base)
{
    return AGC_CAMPO(AGC_REG(base, AGC_CTRL_OFS), AGC_CTRL_EN);
}

void agc_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = AGC_REG(base, AGC_CTRL_OFS);   /* un w1c a 1 se borraría */
    AGC_REG(base, AGC_CTRL_OFS) = (r & ~AGC_CTRL_EN_MSK) | AGC_PON(AGC_CTRL_EN, v);
}

uint32_t agc_gan_valor(uintptr_t base)
{
    return AGC_CAMPO(AGC_REG(base, AGC_GAN_OFS), AGC_GAN_VALOR);
}
