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
    uint32_t ctrl = GANANCIA_Q_PON(GANANCIA_Q_CTRL(base, GANANCIA_Q_CTRL_OFS), 0x0);
    if (ctrl != 0x6) {
        fprintf(stderr, "Error configurando el modo de redondeo.\n");
        return EXIT_FAILURE;
    }

    // Pone la ganancia a 0.5
    uint32_t b = GANANCIA_Q_PON(GANANCIA_Q_B(base, GANANCIA_Q_B_OFS), 0x7FFF);
    if (b != 0x7FFF) {
        fprintf(stderr, "Error configurando la ganancia.\n");
        return EXIT_FAILURE;
    }

    // Habilita la interrupción de desborde
    uint32_t ctrl_irq = GANANCIA_Q_PON(GANANCIA_Q_CTRL(base, GANANCIA_Q_CTRL_OFS), 0x8);
    if (ctrl_irq != 0x6) {
        fprintf(stderr, "Error habilitando la interrupción de desborde.\n");
        return EXIT_FAILURE;
    }

    // Espera a que se genere una ráfaga de muestras
    // Suponemos que esto se maneja fuera del programa

    // Lee el estado y borra el bit de desborde si está establecido
    uint32_t estado = GANANCIA_Q_REG(base, GANANCIA_Q_ESTADO_OFS);
    if (estado & GANANCIA_Q_ESTADO_DESB_MSK) {
        GANANCIA_Q_REG(base, GANANCIA_Q_ESTADO_OFS) |= 0x1;
        printf("Desborde detectado y borrado.\n");
    }

    return EXIT_SUCCESS;
}
