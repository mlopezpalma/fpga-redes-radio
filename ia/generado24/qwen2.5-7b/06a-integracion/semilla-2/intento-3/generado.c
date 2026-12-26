#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <stdint.h>
#include <time.h>
#include "barrido.h"

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s <base>\n", argv[0]);
        return EXIT_FAILURE;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    int id = barrido_comprueba(base);

    if (id == -1) {
        printf("No es un dispositivo de barrido.\n");
        return EXIT_FAILURE;
    } else if (id != BARRIDO_ID_RESET) {
        printf("ID incorrecto: %08X (esperado %08X)\n", id, BARRIDO_ID_RESET);
        return EXIT_FAILURE;
    }

    printf("Dispositivo de barrido correcto.\n");

    // Arrancar el barrido
    barrido_pon_ctrl_en(base, 1);

    struct timespec start, end;

    clock_gettime(CLOCK_MONOTONIC_RAW, &start);

    for (int i = 0; i < BARRIDO_TAMANO * 10; i++) { // 10 segundos a 100ms intervalos
        uint32_t estado_led = barrido_estado_led(base);
        uint32_t estado_pausa = barrido_estado_pausa(base);

        printf("LED: %08X, Pausa: %d\n", estado_led, estado_pausa ? 1 : 0);

        nanosleep(&((struct timespec){.tv_sec = 0, .tv_nsec = 10000000}), NULL);
    }

    // Detener el barrido
    barrido_pon_ctrl_en(base, 0);

    return EXIT_SUCCESS;
}
