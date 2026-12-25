#include <stdio.h>
#include <stdint.h>
#include "ordena.h"
#include <inttypes.h>

#define IP_BASE 0x10000000 // Ejemplo de base para /dev/mem (ajustar según necesidad)

int main() {
    uintptr_t ip_base = IP_BASE;
    
    // Comprobar si hay un ordena en la base
    if (ordena_comprueba(ip_base) == -1) {
        printf("No se encontró un ordena en la base 0x%lx\n", ip_base);
        return 1;
    }
    
    uint32_t forma_n = ordena_forma_n(ip_base);
    uint32_t forma_w = ordena_forma_w(ip_base);
    
    printf("Número de palabras: %u\n", forma_n);
    printf("Tamaño de la palabra en bytes: %u\n", forma_w / 8);
    printf("Bytes por vector: %u\n", (forma_n * forma_w) / 8);

    // Preparar el búfer con los vectores
    uint64_t buffer[64];
    for (size_t i = 0; i < forma_n; ++i) {
        for (size_t j = 0; j < forma_w / 8; ++j) {
            buffer[i * (forma_w / 8) + j] = i << ((forma_w - 1 - j) * 8);
        }
    }

    // Imprimir el contenido del búfer
    for (size_t i = 0; i < forma_n; ++i) {
        printf("Vector %zu: ", i);
        for (size_t j = 0; j < forma_w / 8; ++j) {
            if (j > 0) printf(", ");
            printf("%" PRIx64, buffer[i * (forma_w / 8) + j]);
        }
        printf("\n");
    }

    return 0;
}
