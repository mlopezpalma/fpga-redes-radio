#include <stdint.h>
#include "sw/uart.h"

int uart_comprueba(uintptr_t base) {
    return (UART_REG(base, UART_ID_OFS) == UART_ID_RESET) ? 1 : -1;
}

uint32_t uart_inicia(uintptr_t base) {
    if (!uart_comprueba(base)) {
        return -1;
    }
    uart_pon_ctrl_irq_en(base, 1);
    // Borramos el estado
    uart_borra_estado_rx(base);
    return 0;
}

uint32_t uart_irq(uintptr_t base) {
    uint32_t estado = UART_REG(base, UART_ESTADO_OFS);
    if (estado & UART_ESTADO_RX_MSK) {
        uart_borra_estado_rx(base);
    }
    if (estado & UART_ESTADO_ERR_MSK) {
        uart_borra_estado_err(base);
    }
    if (estado & UART_ESTADO_DESB_MSK) {
        uart_borra_estado_desb(base);
    }
    return estado;
}

uint32_t uart_pendientes(uintptr_t base) {
    return UART_REG(base, UART_OCUP_RX_OFS) & UART_OCUP_RX_VALOR_MSK;
}
