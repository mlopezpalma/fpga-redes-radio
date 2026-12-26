#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <unistd.h>

#define BARRIDO_TAMANO 0x10u

// Funciones definidas en barrido.h
int barrido_comprueba(uintptr_t base);
uint32_t barrido_ctrl_en(uintptr_t base);
void barrido_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t barrido_estado_led(uintptr_t base);
uint32_t barrido_estado_pausa(uintptr_t base);

int main(int argc, char **argv) {
    if (argc != 2) {
        printf("Uso: %s <base>\n", argv[0]);
        return 1;
    }

    // Comprueba si la IP está instalada
    uintptr_t base = strtoul(argv[1], NULL, 16);
    if (barrido_comprueba(base) == -1) {
        printf("La IP %s no está instalada.\n", argv[1]);
        return 1;
    }

    // Pone el control EN a 1
    barrido_pon_ctrl_en(base, 1);

    // Imprime cada 100 ms los LED encendidos y si está en pausa durante 10 segundos
    for (int i = 0; i < 10000; i++) {
        uint32_t estado_led = barrido_estado_led(base);
        printf("LEDs encendidos: %08x, Pausa: %d\n", estado_led, barrido_estado_pausa(base));
        struct timespec tiempo;
        tiempo.tv_sec = 0;
        tiempo.tv_nsec = 100000000; // 100 ms en nanosegundos
        if (nanosleep(&tiempo, NULL) != 0) {
            perror("Error en nanosleep");
            return 1;
        }
    }

    // Pone el control EN a 0
    barrido_pon_ctrl_en(base, 0);

    return 0;
}
