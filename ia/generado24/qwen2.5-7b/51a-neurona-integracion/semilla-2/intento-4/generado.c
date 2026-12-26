#include <stdint.h>
#include <stdio.h>
#include <math.h>
#include <sys/mman.h>
#include <fcntl.h>
#include <unistd.h>

#include "neurona.h"

int neurona_programa(uintptr_t base, double M) {
    uint32_t m0 = 0;
    int desp;

    // Comprueba si es un ID válido
    if (NEURONA_REG(base, NEURONA_ID_OFS) != NEURONA_ID_RESET) {
        return -1;
    }

    // Usa frexp para calcular m0 y desp
    frexp(M, &desp);
    m0 = (uint32_t)(lround(pow(2.0, 15.0 - M))) << NEURONA_M0_VALOR_POS;

    if (m0 >= 0x8000) {
        return -1;
    }

    // Escribe m0 y desp en el registro
    neurona_pon_m0_valor(base, m0);
    neurona_pon_desp_valor(base, (uint32_t)(desp + 15));

    return 0;
}

int main() {
    int fd = open("/dev/uio0", O_RDWR);
    if (fd == -1) {
        perror("open");
        return 1;
    }

    uintptr_t base = (uintptr_t)mmap(NULL, NEURONA_TAMANO, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (base == MAP_FAILED) {
        perror("mmap");
        close(fd);
        return 1;
    }

    int result = neurona_programa(base, 1.5);
    if (result == -1) {
        printf("Error en la programación\n");
    } else {
        printf("Programado con éxito\n");
    }

    munmap((void*)base, NEURONA_TAMANO);
    close(fd);

    return 0;
}
