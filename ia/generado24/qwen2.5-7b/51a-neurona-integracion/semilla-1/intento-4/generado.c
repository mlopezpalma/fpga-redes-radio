#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <math.h>
#include <fcntl.h>
#include <sys/mman.h>
#include "neurona.h"

int neurona_programa(uintptr_t base, double M) {
    uint32_t m0;
    int desp;

    // Comprueba la ID del periférico
    if (NEURONA_REG(base, NEURONA_ID_OFS) != NEURONA_ID_RESET) {
        return -1;
    }

    // Calcula m0 y desp usando frexp
    frexp(M, &desp);
    m0 = (uint32_t)(M * (1 << 15));

    if (m0 >= (1u << 16)) {
        m0 = (1u << 15) - 1;
        desp++;
    } else if (m0 < (1u << 15)) {
        return -1;
    }

    // Ajusta desp para que esté en el rango permitido
    if (desp < 1 || desp > 63) {
        return -1;
    }

    // Escribe m0 y desp en los registros correspondientes
    neurona_pon_m0_valor(base, m0);
    neurona_pon_desp_valor(base, (uint32_t)desp);

    return 0;
}

int main() {
    int fd = open("/dev/uio0", O_RDWR);
    if (fd == -1) {
        perror("open");
        exit(EXIT_FAILURE);
    }

    uintptr_t base = (uintptr_t)mmap(NULL, NEURONA_TAMANO, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (base == (uintptr_t)-1) {
        perror("mmap");
        close(fd);
        exit(EXIT_FAILURE);
    }

    int result = neurona_programa(base, 3.14);

    munmap((void*)base, NEURONA_TAMANO);
    close(fd);

    return result;
}
