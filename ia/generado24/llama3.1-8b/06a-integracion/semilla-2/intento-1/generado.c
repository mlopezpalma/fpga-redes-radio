#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/mman.h>

#define BARRIDO_TAMANO 0x10u

int barrido_comprueba(uintptr_t base) {
    uint32_t id = BARRIDO_REG(base, BARRIDO_ID_OFS);
    return (id == BARRIDO_ID_RESET) ? 0 : -1;
}

uint32_t barrido_ctrl_en(uintptr_t base) {
    return BARRIDO_CAMPO(BARRIDO_REG(base, BARRIDO_CTRL_OFS), CTRL);
}

void barrido_pon_ctrl_en(uintptr_t base, uint32_t v) {
    BARRIDO_REG(base, BARRIDO_CTRL_OFS) = BARRIDO_PON(CTRL, v);
}

uint32_t barrido_estado_led(uintptr_t base) {
    return BARRIDO_CAMPO(BARRIDO_REG(base, BARRIDO_ESTADO_OFS), ESTADO);
}

uint32_t barrido_estado_pausa(uintptr_t base) {
    return (BARRIDO_CAMPO(BARRIDO_REG(base, BARRIDO_ESTADO_OFS), ESTADO) & BARRIDO_ESTADO_PAUSA_MSK) != 0;
}

int main(int argc, char **argv) {
    if (argc != 2) {
        printf("Error: debe proporcionar la base en hexadecimal como argumento\n");
        return EXIT_FAILURE;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    if (barrido_comprueba(base) == -1) {
        printf("No se encontró un barrido de esta versión\n");
        return EXIT_FAILURE;
    }

    barrido_pon_ctrl_en(base, 1);

    struct timespec t;
    while ((t.tv_sec = 0), (t.tv_nsec = 100000000)) {
        printf("%08x %d\n", barrido_estado_led(base), barrido_estado_pausa(base));
        nanosleep(&t, NULL);
    }

    barrido_pon_ctrl_en(base, 0);

    return EXIT_SUCCESS;
}
