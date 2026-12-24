/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "can.h"

int can_comprueba(uintptr_t base)
{
    return CAN_REG(base, CAN_ID_OFS) == CAN_ID ? 0 : -1;
}

void can_dispara_ctrl_envia(uintptr_t base)
{
    CAN_REG(base, CAN_CTRL_OFS) = CAN_CTRL_ENVIA_MSK;
}

uint32_t can_ctrl_irq_en(uintptr_t base)
{
    return CAN_CAMPO(CAN_REG(base, CAN_CTRL_OFS), CAN_CTRL_IRQ_EN);
}

void can_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = CAN_REG(base, CAN_CTRL_OFS);   /* un w1c a 1 se borraría */
    CAN_REG(base, CAN_CTRL_OFS) = (r & ~CAN_CTRL_IRQ_EN_MSK) | CAN_PON(CAN_CTRL_IRQ_EN, v);
}

uint32_t can_estado_pend(uintptr_t base)
{
    return CAN_CAMPO(CAN_REG(base, CAN_ESTADO_OFS), CAN_ESTADO_PEND);
}

uint32_t can_estado_hecho(uintptr_t base)
{
    return CAN_CAMPO(CAN_REG(base, CAN_ESTADO_OFS), CAN_ESTADO_HECHO);
}

void can_borra_estado_hecho(uintptr_t base)
{
    CAN_REG(base, CAN_ESTADO_OFS) = CAN_ESTADO_HECHO_MSK;
}

uint32_t can_estado_perdido(uintptr_t base)
{
    return CAN_CAMPO(CAN_REG(base, CAN_ESTADO_OFS), CAN_ESTADO_PERDIDO);
}

void can_borra_estado_perdido(uintptr_t base)
{
    CAN_REG(base, CAN_ESTADO_OFS) = CAN_ESTADO_PERDIDO_MSK;
}

uint32_t can_estado_rx(uintptr_t base)
{
    return CAN_CAMPO(CAN_REG(base, CAN_ESTADO_OFS), CAN_ESTADO_RX);
}

void can_borra_estado_rx(uintptr_t base)
{
    CAN_REG(base, CAN_ESTADO_OFS) = CAN_ESTADO_RX_MSK;
}

uint32_t can_estado_err(uintptr_t base)
{
    return CAN_CAMPO(CAN_REG(base, CAN_ESTADO_OFS), CAN_ESTADO_ERR);
}

void can_borra_estado_err(uintptr_t base)
{
    CAN_REG(base, CAN_ESTADO_OFS) = CAN_ESTADO_ERR_MSK;
}

uint32_t can_tx_id_valor(uintptr_t base)
{
    return CAN_CAMPO(CAN_REG(base, CAN_TX_ID_OFS), CAN_TX_ID_VALOR);
}

void can_pon_tx_id_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = CAN_REG(base, CAN_TX_ID_OFS);   /* un w1c a 1 se borraría */
    CAN_REG(base, CAN_TX_ID_OFS) = (r & ~CAN_TX_ID_VALOR_MSK) | CAN_PON(CAN_TX_ID_VALOR, v);
}

uint32_t can_tx_dlc_valor(uintptr_t base)
{
    return CAN_CAMPO(CAN_REG(base, CAN_TX_DLC_OFS), CAN_TX_DLC_VALOR);
}

void can_pon_tx_dlc_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = CAN_REG(base, CAN_TX_DLC_OFS);   /* un w1c a 1 se borraría */
    CAN_REG(base, CAN_TX_DLC_OFS) = (r & ~CAN_TX_DLC_VALOR_MSK) | CAN_PON(CAN_TX_DLC_VALOR, v);
}

uint32_t can_tx_datos_alto_valor(uintptr_t base)
{
    return CAN_REG(base, CAN_TX_DATOS_ALTO_OFS);
}

void can_pon_tx_datos_alto_valor(uintptr_t base, uint32_t v)
{
    CAN_REG(base, CAN_TX_DATOS_ALTO_OFS) = v;
}

uint32_t can_tx_datos_bajo_valor(uintptr_t base)
{
    return CAN_REG(base, CAN_TX_DATOS_BAJO_OFS);
}

void can_pon_tx_datos_bajo_valor(uintptr_t base, uint32_t v)
{
    CAN_REG(base, CAN_TX_DATOS_BAJO_OFS) = v;
}

uint32_t can_rx_id_valor(uintptr_t base)
{
    return CAN_CAMPO(CAN_REG(base, CAN_RX_ID_OFS), CAN_RX_ID_VALOR);
}

uint32_t can_rx_dlc_valor(uintptr_t base)
{
    return CAN_CAMPO(CAN_REG(base, CAN_RX_DLC_OFS), CAN_RX_DLC_VALOR);
}

uint32_t can_rx_datos_alto_valor(uintptr_t base)
{
    return CAN_REG(base, CAN_RX_DATOS_ALTO_OFS);
}

uint32_t can_rx_datos_bajo_valor(uintptr_t base)
{
    return CAN_REG(base, CAN_RX_DATOS_BAJO_OFS);
}
