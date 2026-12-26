#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <sys/mman.h>
#include "ganancia_q.h"

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s <base_del_periferico>\n", argv[0]);
        return EXIT_FAILURE;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);

    // Comprueba si el periférico está presente
    if (ganancia_q_comprueba(base) == -1) {
        fprintf(stderr, "No se encontró un ganancia_q en la dirección proporcionada.\n");
        return EXIT_FAILURE;
    }

    // Pone el modo de redondeo al par y la saturación
    uint32_t ctrl = GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS);
    ctrl &= ~GANANCIA_Q_CTRL_MODO_MSK;
    ctrl |= (0x0 << GANANCIA_Q_CTRL_MODO_POS) | (1 << GANANCIA_Q_CTRL_SAT_POS);
    GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS) = ctrl;

    // Pone la ganancia a 0.5
    uint32_t b = GANANCIA_Q_REG(base, GANANCIA_Q_B_OFS);
    b &= ~GANANCIANCIA_Q_B_VALOR_MSK;
    b |= (0x7FFF << GANANCIA_Q_B_VALOR_POS);
    GANANCIA_Q_REG(base, GANANCIA_Q_B_OFS) = b;

    // Habilita la interrupción de desborde
    ctrl = GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS);
    ctrl |= (1 << GANANCIA_Q_CTRL_IRQ_EN_POS);
    GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS) = ctrl;

    // Espera a que se genere una ráfaga de muestras
    // Suponemos que esto se maneja fuera del programa

    // Lee el estado y borra el bit de desborde si está establecido
    uint32_t estado = GANANCIA_Q_REG(base, GANANCIA_Q_ESTADO_OFS);
    if (estado & GANANCIA_Q_ESTADO_DESB_MSK) {
        GANANCIA_Q_REG(base, GANANCIA_Q_ESTADO_OFS) |= 1;
        printf("Desborde detectado y borrado.\n");
    }

    return EXIT_SUCCESS;
}
