#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include "ordena.h"
#include <sys/mman.h>
#include <fcntl.h>
#include <unistd.h>

#define BASE_MEM /dev/mem
#define BASE_ADDR 0x12345678 /* Cambia a la base real del ordena */

int main() {
    int fd = open(BASE_MEM, O_RDWR);
    if (fd == -1) {
        perror("open");
        return 1;
    }
    void *base = mmap(NULL, ORDENA_TAMANO, PROT_READ | PROT_WRITE, MAP_SHARED, fd, BASE_ADDR);
    close(fd);
    if (base == MAP_FAILED) {
        perror("mmap");
        return 1;
    }

    /* Comprueba si hay un ordena de esta versión */
    int id = ordena_comprueba((uintptr_t)base);
    if (id != -1) {
        printf("Encuentra un ordena de ID %08X\n", id);

        uint32_t n = ordena_forma_n((uintptr_t)base);
        uint32_t w = ordena_forma_w((uintptr_t)base);
        printf("N: %d, W: %d\n", n, w);
        size_t bytes_per_word = (n * w) / 8;
        printf("Bytes por palabra: %zu\n", bytes_per_word);

        /* Prepara los vectores para el DMA */
        uint64_t buffer[64];
        for (size_t i = 0; i < 64; ++i) {
            buffer[i] = 0x123456789ABCDEF0ull + i * bytes_per_word;
        }

        /* Aquí podrías preparar y enviar los vectores al DMA */
        printf("Buffer preparado para el DMA:\n");
        for (size_t i = 0; i < 64; ++i) {
            printf("%016llx\n", buffer[i]);
        }
    } else {
        printf("No se encuentra un ordena de esta versión.\n");
    }

    munmap(base, ORDENA_TAMANO);
    return 0;
}
