#include "uart.h"

int uart_comprueba(uintptr_t base) {
    if (UART_REG(base, UART_ID_OFS) == UART_ID_RESET) {
        return 1;
    }
    return -1;
}

uint32_t uart_inicia(uintptr_t base) {
    // Comprobar el ID
    int result = uart_comprueba(base);
    if (result != 1) {
        return result; // No es un UART de la versión esperada
    }

    // Borrar ESTADO y activar IRQ_EN
    uart_borra_estado_rx(base);
    uart_pon_ctrl_irq_en(base, 1);

    return 0;
}

uint32_t uart_irq(uintptr_t base) {
    uint32_t estado = UART_REG(base, UART_ESTADO_OFS);
    // Borrar los bits correspondientes a IRQ
    uart_borra_estado_rx(base);
    uart_borra_estado_err(base);
    uart_borra_estado_desb(base);

    return estado;
}

uint32_t uart_pendientes(uintptr_t base) {
    return UART_REG(base, UART_OCUP_RX_OFS) & UART_OCUP_RX_VALOR_MSK;
}
