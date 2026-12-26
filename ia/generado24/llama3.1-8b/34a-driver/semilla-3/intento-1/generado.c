#include "sw/uart.h"

void uart_inicia(uintptr_t base) {
    if (uart_comprueba(base) == -1) return;

    uint32_t id = UART_REG(base, UART_ID_OFS);
    if (id != UART_ID_RESET) return;

    // Borrar ESTADO
    uart_borra_estado_rx(base);
    uart_borra_estado_err(base);
    uart_borra_estado_desb(base);

    // Poner IRQ_EN a 1
    uart_pon_ctrl_irq_en(base, 1);
}

uint32_t uart_irq(uintptr_t base) {
    if (uart_comprueba(base) == -1) return -1;

    uint32_t estado = UART_REG(base, UART_ESTADO_OFS);

    // Borrar ESTADO
    uart_borra_estado_rx(base);
    uart_borra_estado_err(base);
    uart_borra_estado_desb(base);

    // Devolver código según lo que había en ESTADO
    if (UART_CAMPO(estado, UART_ESTADO_RX) == 1)
        return 1;
    else if (UART_CAMPO(estado, UART_ESTADO_ERR) == 2)
        return 4;
    else if (UART_CAMPO(estado, UART_ESTADO_DESB) == 4)
        return 8;

    // Si nada de lo anterior se cumple, debe haber habido un error de parada
    return 2;
}

uint32_t uart_pendientes(uintptr_t base) {
    if (uart_comprueba(base) == -1) return -1;

    uint32_t ocup_rx = UART_REG(base, UART_OCUP_RX_OFS);
    return UART_CAMPO(ocup_rx, UART_OCUP_RX_VALOR);
}
