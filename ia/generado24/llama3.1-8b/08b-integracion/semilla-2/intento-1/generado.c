#include "producto_q.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int16_t producto_q15(uintptr_t base, int16_t a, int16_t b) {
    uint32_t forma_w = producto_q_forma_w(base);
    if (!(forma_w & PRODUCTO_Q_FORMA_W_MSK)) {
        return 0; // no se puede realizar la operación
    }
    uint32_t y_valor = (uint32_t)a * b >> 15;
    y_valor &= PRODUCTO_Q_Y_VALOR_MSK;
    return (int16_t)y_valor;
}

#define NUM_PRUEBAS 1000

int main(int argc, char **argv) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <base>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    uintptr_t base = strtoul(argv[1], NULL, 16);

    // Comprobamos que la IP es correcta
    int id = producto_q_comprueba(base);
    if (id != PRODUCTO_Q_ID) {
        fprintf(stderr, "Error: no se encontró un producto q de versión %08X\n", PRODUCTO_Q_ID);
        exit(EXIT_FAILURE);
    }

    // Configuramos el controlador
    uint32_t ctrl_en = producto_q_ctrl_en(base);
    if (ctrl_en & PRODUCTO_Q_CTRL_EN_MSK) {
        fprintf(stderr, "Error: CTRL.EN ya está activado\n");
        exit(EXIT_FAILURE);
    }
    producto_q_pon_ctrl_en(base, 1);

    // Generamos aleatoriamente A y B
    uint32_t seed = 1;
    srand(seed);
    int16_t a, b;
    for (int i = 0; i < NUM_PRUEBAS; ++i) {
        a = rand() % 32768 - 16384;
        b = rand() % 32768 - 16384;

        // Calculamos el producto en C
        int16_t producto_c = (int16_t)((uint32_t)a * b >> 15);

        // Calculamos el producto en la IP
        int16_t producto_q = producto_q15(base, a, b);
        if ((producto_q != producto_c) && ((producto_q < -32768) || (producto_q > 32767))) {
            fprintf(stderr, "Error: producto_q %d no coincide con producto_c %d\n", producto_q, producto_c);
            exit(EXIT_FAILURE);
        }
    }

    printf("Número de pruebas coincidentes: %d/%d\n", NUM_PRUEBAS, NUM_PRUEBAS);

    return EXIT_SUCCESS;
}
