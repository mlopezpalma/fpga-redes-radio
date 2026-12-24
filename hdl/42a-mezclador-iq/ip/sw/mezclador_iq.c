/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "mezclador_iq.h"

int mezclador_iq_comprueba(uintptr_t base)
{
    return MEZCLADOR_IQ_REG(base, MEZCLADOR_IQ_ID_OFS) == MEZCLADOR_IQ_ID ? 0 : -1;
}

uint32_t mezclador_iq_ctrl_en(uintptr_t base)
{
    return MEZCLADOR_IQ_CAMPO(MEZCLADOR_IQ_REG(base, MEZCLADOR_IQ_CTRL_OFS), MEZCLADOR_IQ_CTRL_EN);
}

void mezclador_iq_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = MEZCLADOR_IQ_REG(base, MEZCLADOR_IQ_CTRL_OFS);   /* un w1c a 1 se borraría */
    MEZCLADOR_IQ_REG(base, MEZCLADOR_IQ_CTRL_OFS) = (r & ~MEZCLADOR_IQ_CTRL_EN_MSK) | MEZCLADOR_IQ_PON(MEZCLADOR_IQ_CTRL_EN, v);
}

uint32_t mezclador_iq_fcw_valor(uintptr_t base)
{
    return MEZCLADOR_IQ_REG(base, MEZCLADOR_IQ_FCW_OFS);
}

void mezclador_iq_pon_fcw_valor(uintptr_t base, uint32_t v)
{
    MEZCLADOR_IQ_REG(base, MEZCLADOR_IQ_FCW_OFS) = v;
}
