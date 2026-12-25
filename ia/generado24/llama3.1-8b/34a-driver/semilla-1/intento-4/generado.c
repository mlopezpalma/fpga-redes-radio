#include "sw/uart.h"

int uart_comprueba(uintptr_t base) {
    uint32_t id = UART_REG(base, UART_ID_OFS);
    if (id == UART_ID_RESET)
        return -1; // No es un UART de esta versión
    uint32_t estado = UART_ESTADO(base); // Obtener el estado actual
    uart_borra_estado_rx(base); // Borrar el estado RX anterior
    uart_pon_ctrl_irq_en(base, 1); // Activar las interrupciones
    return 0;
}

uint32_t uart_irq(uintptr_t base) {
    uint32_t codigo_error = 0;
    if (uart_estado_desb(base)) {
        codigo_error |= 4; // Desborde
    }
    if (uart_estado_err(base)) {
        codigo_error |= 2; // Error de parada
    }
    uart_borra_estado(base); // Borrar el estado actual
    return codigo_error;
}

uint32_t uart_pendientes(uintptr_t base) {
    return uart_ocup_rx_valor(base);
}
