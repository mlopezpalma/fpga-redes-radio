#include "uart.h"

int uart_comprueba(uintptr_t base) {
    if (UART_REG(base, UART_ID_OFS) == UART_ID_RESET) {
        return 1;
    }
    return -1;
}

uint32_t uart_inicia(uintptr_t base) {
    uint32_t id = UART_REG(base, UART_ID_OFS);
    if (id != UART_ID_RESET) {
        return -1;
    }
    uart_pon_ctrl_irq_en(base, 0x01); // Habilita IRQ
    uart_borra_estado_rx(base);       // Borra el estado inicial
    return 0;
}

uint32_t uart_irq(uintptr_t base) {
    uint32_t estado = UART_REG(base, UART_ESTADO_OFS);
    uart_borra_estado_rx(base); // Borra los flags de error y desbordamiento
    uart_borra_estado_err(base);
    uart_borra_estado_desb(base);
    return estado;
}

uint32_t uart_pendientes(uintptr_t base) {
    return UART_REG(base, UART_OCUP_RX_OFS) & UART_OCUP_RX_VALOR_MSK;
}
