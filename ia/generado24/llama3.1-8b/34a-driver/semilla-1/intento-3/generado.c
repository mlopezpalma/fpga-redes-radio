#include "sw/uart.h"

int uart_comprueba(uintptr_t base) {
    uint32_t id = UART_REG(base, UART_ID_OFS);
    if (id == UART_ID_RESET)
        return -1; // No es un UART de esta versión
    uint32_t estado = UART_ESTADO(base); // Obtener el estado actual
    UART_BORRA_ESTADO_RX(base); // Borrar el estado RX anterior
    UART_PON_CTRL_IRQ_EN(base, 1); // Activar las interrupciones
    return 0;
}

uint32_t uart_irq(uintptr_t base) {
    uint32_t estado = UART_ESTADO(base);
    uint32_t codigo_error = 0;
    if (UART_CAMPO(estado, ESTADO_DESB_MSK)) {
        codigo_error |= 4; // Desborde
    }
    if (UART_CAMPO(estado, ESTADO_ERR_MSK)) {
        codigo_error |= 2; // Error de parada
    }
    UART_BORRA_ESTADO(base); // Borrar el estado actual
    return codigo_error;
}

uint32_t uart_pendientes(uintptr_t base) {
    return UART_OCUP_RX_VALOR(base);
}
