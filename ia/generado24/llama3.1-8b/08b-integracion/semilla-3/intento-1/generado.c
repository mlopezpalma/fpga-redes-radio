#include <stdio.h>
#include <stdlib.h>
#include "producto_q.h"

int16_t producto_q15(uintptr_t base, int16_t a, int16_t b) {
    uint32_t valor_a = producto_q_a_valor(base);
    uint32_t valor_b = producto_q_b_valor(base);

    // Redondeo a par y saturación
    int32_t producto = (int32_t)a * b;
    if ((producto >> 15) != 0) {
        producto += 1 << 14; // Saturación positiva
    } else if ((producto >> 15) == -1) {
        producto -= 1 << 14; // Saturación negativa
    }
    producto >>= 15;

    uint32_t valor_y = (uint16_t)producto;
    producto_q_pon_a_valor(base, valor_a);
    producto_q_pon_b_valor(base, valor_b);
    producto_q_pon_ctrl_en(base, 1);

    return valor_y;
}

int main(int argc, char **argv) {
    if (argc != 2) {
        printf("Uso: %s <base>\n", argv[0]);
        exit(1);
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    int id = producto_q_comprueba(base);

    if (id == PRODUCTO_Q_ID_RESET) {
        printf("Error: No se encuentra el dispositivo con ID %08x\n", PRODUCTO_Q_ID_RESET);
        exit(1);
    }

    srand(1); // Semilla fija para la generación de números aleatorios

    int coincidencias = 0;
    for (int i = 0; i < 1000; i++) {
        int16_t a = rand() % 32768 - 16384; // Q15
        int16_t b = rand() % 32768 - 16384; // Q15

        uint32_t valor_a = (uint16_t)a << 15;
        uint32_t valor_b = (uint16_t)b << 15;

        producto_q_pon_a_valor(base, valor_a);
        producto_q_pon_b_valor(base, valor_b);

        int16_t y_c = a * b >> 15; // Cálculo en C

        int16_t y_perif = producto_q_y_valor(base);

        if (y_perif == y_c) {
            coincidencias++;
        }
    }

    printf("Coincidencias: %d\n", coincidencias);
    return 0;
}
