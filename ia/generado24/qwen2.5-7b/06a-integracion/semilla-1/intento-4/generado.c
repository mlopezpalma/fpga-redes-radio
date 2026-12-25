#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "barrido.h"

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s <base>\n", argv[0]);
        return 1;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    int id = barrido_comprueba(base);

    if (id != BARRIDO_ID_RESET) {
        fprintf(stderr, "No es un barrido de LED con pausa.\n");
        return 1;
    }

    printf("Barrido de LED con pausa encontrado en base %p\n", (void *)base);
    uint32_t ctrl = BARRIDO_REG(base, BARRIDO_CTRL_OFS);

    if (!(ctrl & BARRIDO_CTRL_EN_MSK)) {
        barrido_pon_ctrl_en(base, 1);
        printf("Barrido arrancado.\n");
    }

    struct timespec start_time, end_time;
    clock_gettime(CLOCK_MONOTONIC_RAW, &start_time);
    end_time = (struct timespec){.tv_sec = start_time.tv_sec + 10};

    while ((clock_gettime(CLOCK_MONOTONIC_RAW, &start_time)) < end_time) {
        nanosleep(&((struct timespec){.tv_nsec = 100000000}), NULL); // Espera 100 ms
        uint32_t estado_led = BARRIDO_REG(base, BARRIDO_ESTADO_OFS);
        printf("LED: %08X, Pausa: %u\n", estado_led & BARRIDO_ESTADO_LED_MSK,
               (estado_led & BARRIDO_ESTADO_PAUSA_MSK) != 0);
    }

    barrido_pon_ctrl_en(base, 0);
    printf("Barrido detenido.\n");

    return 0;
}
