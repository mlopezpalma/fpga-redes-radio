#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "ordena.h"

#define BUFFER_SIZE (64 * 8)

int main(int argc, char* argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s <base_hex>\n", argv[0]);
        return EXIT_FAILURE;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    if (!ordena_comprueba(base)) {
        printf("No se encontró un ordena en la dirección proporcionada.\n");
        return EXIT_FAILURE;
    }

    uint32_t forma_n = ordena_forma_n(base);
    uint32_t forma_w = ordena_forma_w(base);

    if (forma_n == 0 || forma_w == 0) {
        printf("Parámetros de la red no válidos.\n");
        return EXIT_FAILURE;
    }

    size_t bytes_por_palabra = forma_n * forma_w / 8;
    printf("Bytes por palabra: %zu\n", bytes_por_palabra);

    uint64_t buffer[BUFFER_SIZE];
    for (size_t i = 0; i < BUFFER_SIZE; ++i) {
        buffer[i] = 0x123456789ABCDEF0ull & 0xFFFFFFFFFFFF0000ull; // Empaquetado con 0 en bits bajos
    }

    // Aquí se haría la preparación para el DMA, pero no es necesario en esta versión.
    
    return EXIT_SUCCESS;
}
