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
    int ret;

    // Comprueba si el periférico está presente
    if (ganancia_q_comprueba(base) == -1) {
        fprintf(stderr, "No se encontró un ganancia_q en la dirección proporcionada.\n");
        return EXIT_FAILURE;
    }

    // Pone el modo de redondeo al par y la saturación
    ret = ganancia_q_pon_ctrl_modo(base, GANANCIA_Q_CTRL_MODO_POS);
    if (ret != 0) {
        fprintf(stderr, "Error configurando el modo de redondeo.\n");
        return EXIT_FAILURE;
    }

    // Pone la ganancia a 0.5
    ret = ganancia_q_pon_b_valor(base, GANANCIA_Q_B_VALOR_MSK);
    if (ret != 0) {
        fprintf(stderr, "Error configurando la ganancia.\n");
        return EXIT_FAILURE;
    }

    // Habilita la interrupción de desborde
    ret = ganancia_q_pon_ctrl_irq_en(base, GANANCIA_Q_CTRL_IRQ_EN_MSK);
    if (ret != 0) {
        fprintf(stderr, "Error habilitando la interrupción de desborde.\n");
        return EXIT_FAILURE;
    }

    // Espera a que se genere una ráfaga de muestras
    // Suponemos que esto se maneja fuera del programa

    // Lee el estado y borra el bit de desborde si está establecido
    uint32_t estado = ganancia_q_estado_desb(base);
    if (estado & GANANCIA_Q_ESTADO_DESB_MSK) {
        ret = ganancia_q_borra_estado_desb(base);
        if (ret != 0) {
            fprintf(stderr, "Error borrando el bit de desborde.\n");
            return EXIT_FAILURE;
        }
        printf("Desborde detectado y borrado.\n");
    }

    return EXIT_SUCCESS;
}
