#include <stdint.h>
#include <stdio.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <unistd.h>

#include "ganancia_q.h"

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <base_address>\n", argv[0]);
        return 1;
    }

    // Convertir la base_address a un número entero
    uintptr_t base = strtoul(argv[1], NULL, 16);

    // Comprueba el registro ID
    int resultado_comprueba = ganancia_q_comprueba(base);
    if (resultado_comprueba == -1) {
        fprintf(stderr, "No es un ganancia_q\n");
        return 1;
    } else if (resultado_comprueba != GANANCIA_Q_ID_RESET) {
        fprintf(stderr, "ID incorrecto: esperado %08X, obtenido %08X\n", GANANCIA_Q_ID_RESET, resultado_comprueba);
        return 1;
    }

    // Pone el modo de redondeo al par y la saturación
    uint32_t ctrl = ganancia_q_ctrl_modo(base) | (2 << GANANCIA_Q_CTRL_MODO_POS); // Modo par
    ganancia_q_pon_ctrl_sat(base, 1); // Saturación habilitada

    // Establece la ganancia a 0.5
    uint32_t b_valor = 0x7FFF >> 16;
    ganancia_q_pon_b_valor(base, b_valor);

    // Habilita la interrupción de desborde
    uint32_t ctrl_irq = ganancia_q_ctrl_irq_en(base) | (1 << GANANCIA_Q_CTRL_IRQ_EN_POS);
    ganancia_q_pon_ctrl_irq_en(base, ctrl_irq);

    // Espera a que se produzca una ráfaga de muestras
    printf("Esperando ráfaga de muestras...\n");
    sleep(2); // Simulación de espera

    // Lee el registro ESTADO
    uint32_t estado = ganancia_q_estado_desb(base);
    if (estado & GANANCIA_Q_ESTADO_DESB_MSK) {
        printf("Se ha producido un desborde.\n");
        // Borra el bit DESB
        ganancia_q_borra_estado_desb(base);
    } else {
        printf("No se ha producido ningún desborde.\n");
    }

    return 0;
}
