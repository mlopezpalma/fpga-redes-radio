#include "sw/uart.h"

int uart_inicia(uintptr_t base) {
    // Comprueba si es un UART de esta versión
    if (uart_comprueba(base) != 0) {
        return -1; // No es un UART 34a
    }

    // Borra el estado actual
    uart_borra_estado_rx(base);
    uart_borra_estado_err(base);
    uart_borra_estado_desb(base);

    // Pone IRQ_EN a 1
    uart_pon_ctrl_irq_en(base, 1);

    return 0; // Se inició correctamente
}

uint32_t uart_irq(uintptr_t base) {
    uint32_t estado = UART_REG(base, UART_ESTADO_OFS);
    uint32_t codigo = 0;

    if (UART_CAMPO(estado, UART_ESTADO_RX)) {
        codigo |= 1;
    }
    if (UART_CAMPO(estado, UART_ESTADO_ERR)) {
        codigo |= 2;
    }
    if (UART_CAMPO(estado, UART_ESTADO_DESB)) {
        codigo |= 4;
    }

    // Borra el estado actual
    uart_borra_estado_rx(base);
    uart_borra_estado_err(base);
    uart_borra_estado_desb(base);

    return codigo;
}

uint32_t uart_pendientes(uintptr_t base) {
    return UART_REG(base, UART_OCUP_RX_OFS);
}
