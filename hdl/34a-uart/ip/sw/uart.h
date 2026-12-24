/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 34a-uart: UART 8N1 con sobremuestreo. Igual en cualquier procesador: solo cambia la base. */
#ifndef UART_H
#define UART_H
#include <stdint.h>

#define UART_TAMANO 0x10u
#define UART_ID 0x34A00100u

/* ID: Identificador: 34A, versión 1.0 */
#define UART_ID_OFS 0x00u
#define UART_ID_RESET 0x34A00100u

/* CTRL: Control */
#define UART_CTRL_OFS 0x04u
#define UART_CTRL_IRQ_EN_POS 0u
#define UART_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define UART_ESTADO_OFS 0x08u
#define UART_ESTADO_RX_POS 0u
#define UART_ESTADO_RX_MSK 0x00000001u
#define UART_ESTADO_ERR_POS 1u
#define UART_ESTADO_ERR_MSK 0x00000002u
#define UART_ESTADO_DESB_POS 2u
#define UART_ESTADO_DESB_MSK 0x00000004u
#define UART_ESTADO_TX_LISTO_POS 3u
#define UART_ESTADO_TX_LISTO_MSK 0x00000008u

/* OCUP_RX: Bytes en el FIFO de recepción */
#define UART_OCUP_RX_OFS 0x0Cu
#define UART_OCUP_RX_VALOR_POS 0u
#define UART_OCUP_RX_VALOR_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define UART_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define UART_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define UART_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un uart de esta versión; -1 si no */
int uart_comprueba(uintptr_t base);
uint32_t uart_ctrl_irq_en(uintptr_t base);
void uart_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t uart_estado_rx(uintptr_t base);
void uart_borra_estado_rx(uintptr_t base);
uint32_t uart_estado_err(uintptr_t base);
void uart_borra_estado_err(uintptr_t base);
uint32_t uart_estado_desb(uintptr_t base);
void uart_borra_estado_desb(uintptr_t base);
uint32_t uart_estado_tx_listo(uintptr_t base);
uint32_t uart_ocup_rx_valor(uintptr_t base);

#endif
