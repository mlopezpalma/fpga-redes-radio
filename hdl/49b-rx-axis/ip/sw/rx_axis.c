/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "rx_axis.h"

int rx_axis_comprueba(uintptr_t base)
{
    return RX_AXIS_REG(base, RX_AXIS_ID_OFS) == RX_AXIS_ID ? 0 : -1;
}

uint32_t rx_axis_forma_valor(uintptr_t base)
{
    return RX_AXIS_CAMPO(RX_AXIS_REG(base, RX_AXIS_FORMA_OFS), RX_AXIS_FORMA_VALOR);
}

uint32_t rx_axis_ctrl_modo2r(uintptr_t base)
{
    return RX_AXIS_CAMPO(RX_AXIS_REG(base, RX_AXIS_CTRL_OFS), RX_AXIS_CTRL_MODO2R);
}

void rx_axis_pon_ctrl_modo2r(uintptr_t base, uint32_t v)
{
    uint32_t r = RX_AXIS_REG(base, RX_AXIS_CTRL_OFS);   /* un w1c a 1 se borraría */
    RX_AXIS_REG(base, RX_AXIS_CTRL_OFS) = (r & ~RX_AXIS_CTRL_MODO2R_MSK) | RX_AXIS_PON(RX_AXIS_CTRL_MODO2R, v);
}

uint32_t rx_axis_estado_eng(uintptr_t base)
{
    return RX_AXIS_CAMPO(RX_AXIS_REG(base, RX_AXIS_ESTADO_OFS), RX_AXIS_ESTADO_ENG);
}

uint32_t rx_axis_desborde_valor(uintptr_t base)
{
    return RX_AXIS_CAMPO(RX_AXIS_REG(base, RX_AXIS_DESBORDE_OFS), RX_AXIS_DESBORDE_VALOR);
}
