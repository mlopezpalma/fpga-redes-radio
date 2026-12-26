#include <stdio.h>
#include <stdint.h>
#include <unistd.h>
#include <sys/mman.h>
#include <fcntl.h>
#include "barrido.h"

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s <base>\n", argv[0]);
        return 1;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    
    // Comprueba si es un barrido válido
    if (barrido_comprueba(base) != BARRIDO_ID_RESET) {
        fprintf(stderr, "No es un barrido de ID correcto.\n");
        return 1;
    }

    printf("Barrido iniciado con base %p\n", (void *)base);

    // Arranca el barrido
    uint32_t en = BARRIDO_PON(BARRIDO_CTRL_EN_MSK, 1);
    barrido_pon_ctrl_en(base, en);

    // Espera diez segundos
    for (int i = 0; i < 100; ++i) {
        sleep(1); // Espera un segundo

        uint32_t estado_led = BARRIDO_REG(base, BARRIDO_ESTADO_OFS);
        printf("LED: %08X, Pausa: %u\n", estado_led, BARRIDO_CAMPO(estado_led, BARRIDO_ESTADO_PAUSA));

        if (BARRIDO_CAMPO(estado_led, BARRIDO_ESTADO_PAUSA)) {
            printf("Barrido en pausa.\n");
            break;
        }
    }

    // Detiene el barrido
    en = BARRIDO_PON(BARRIDO_CTRL_EN_MSK, 0);
    barrido_pon_ctrl_en(base, en);

    return 0;
}
