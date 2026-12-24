/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "uart.h"

int uart_comprueba(uintptr_t base)
{
    return UART_REG(base, UART_ID_OFS) == UART_ID ? 0 : -1;
}

uint32_t uart_ctrl_irq_en(uintptr_t base)
{
    return UART_CAMPO(UART_REG(base, UART_CTRL_OFS), UART_CTRL_IRQ_EN);
}

void uart_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = UART_REG(base, UART_CTRL_OFS);   /* un w1c a 1 se borraría */
    UART_REG(base, UART_CTRL_OFS) = (r & ~UART_CTRL_IRQ_EN_MSK) | UART_PON(UART_CTRL_IRQ_EN, v);
}

uint32_t uart_estado_rx(uintptr_t base)
{
    return UART_CAMPO(UART_REG(base, UART_ESTADO_OFS), UART_ESTADO_RX);
}

void uart_borra_estado_rx(uintptr_t base)
{
    UART_REG(base, UART_ESTADO_OFS) = UART_ESTADO_RX_MSK;
}

uint32_t uart_estado_err(uintptr_t base)
{
    return UART_CAMPO(UART_REG(base, UART_ESTADO_OFS), UART_ESTADO_ERR);
}

void uart_borra_estado_err(uintptr_t base)
{
    UART_REG(base, UART_ESTADO_OFS) = UART_ESTADO_ERR_MSK;
}

uint32_t uart_estado_desb(uintptr_t base)
{
    return UART_CAMPO(UART_REG(base, UART_ESTADO_OFS), UART_ESTADO_DESB);
}

void uart_borra_estado_desb(uintptr_t base)
{
    UART_REG(base, UART_ESTADO_OFS) = UART_ESTADO_DESB_MSK;
}

uint32_t uart_estado_tx_listo(uintptr_t base)
{
    return UART_CAMPO(UART_REG(base, UART_ESTADO_OFS), UART_ESTADO_TX_LISTO);
}

uint32_t uart_ocup_rx_valor(uintptr_t base)
{
    return UART_CAMPO(UART_REG(base, UART_OCUP_RX_OFS), UART_OCUP_RX_VALOR);
}
