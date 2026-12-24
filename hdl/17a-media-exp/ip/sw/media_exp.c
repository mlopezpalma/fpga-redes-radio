/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "media_exp.h"

int media_exp_comprueba(uintptr_t base)
{
    return MEDIA_EXP_REG(base, MEDIA_EXP_ID_OFS) == MEDIA_EXP_ID ? 0 : -1;
}

uint32_t media_exp_ctrl_en(uintptr_t base)
{
    return MEDIA_EXP_CAMPO(MEDIA_EXP_REG(base, MEDIA_EXP_CTRL_OFS), MEDIA_EXP_CTRL_EN);
}

void media_exp_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = MEDIA_EXP_REG(base, MEDIA_EXP_CTRL_OFS);   /* un w1c a 1 se borraría */
    MEDIA_EXP_REG(base, MEDIA_EXP_CTRL_OFS) = (r & ~MEDIA_EXP_CTRL_EN_MSK) | MEDIA_EXP_PON(MEDIA_EXP_CTRL_EN, v);
}

uint32_t media_exp_k_valor(uintptr_t base)
{
    return MEDIA_EXP_CAMPO(MEDIA_EXP_REG(base, MEDIA_EXP_K_OFS), MEDIA_EXP_K_VALOR);
}

uint32_t media_exp_ocupacion_valor(uintptr_t base)
{
    return MEDIA_EXP_CAMPO(MEDIA_EXP_REG(base, MEDIA_EXP_OCUPACION_OFS), MEDIA_EXP_OCUPACION_VALOR);
}
