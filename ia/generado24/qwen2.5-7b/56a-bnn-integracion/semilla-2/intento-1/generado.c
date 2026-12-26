#include <stdio.h>
#include <stdint.h>
#include <unistd.h>
#include <sys/mman.h>
#include <fcntl.h>
#include <string.h>
#include "bnn.h"

#define FIFO_SIZE 8

int bnn_espera(uintptr_t base, unsigned ms) {
    uint32_t desb = BNN_ESTADO_DESB_MSK;
    uint32_t res = 0;
    struct timespec start, now;

    clock_gettime(CLOCK_REALTIME, &start);
    do {
        nanosleep(&now, &now); // Sleep for 1ms
        res = BNN_ESTADO_RES_MSK & BNN_REG(base, BNN_ESTADO_OFS);
        if (res) {
            return BNN_OCUPACION_VALOR_MSK & BNN_REG(base, BNN_OCUPACION_OFS);
        }
    } while ((BNN_REG(base, BNN_ESTADO_OFS) & desb) == 0 && ms-- > 0);

    if (ms == 0) {
        return -1;
    }

    bnn_borra_estado_res(base);
    if (BNN_ESTADO_DESB_MSK & BNN_REG(base, BNN_ESTADO_OFS)) {
        return -2;
    }

    return res;
}

void imprime_forma(uintptr_t base) {
    uint32_t n0 = BNN_FORMA_N0_MSK & BNN_REG(base, BNN_FORMA_OFS);
    uint32_t n1 = (BNN_FORMA_N1_MSK & BNN_REG(base, BNN_FORMA_OFS)) >> 16;
    uint32_t n2 = (BNN_FORMA_N2_MSK & BNN_REG(base, BNN_FORMA_OFS)) >> 24;

    printf("FORMA: N0=%u, N1=%u, N2=%u\n", n0, n1, n2);
}

int main() {
    int fd = open("/dev/uio0", O_RDWR);
    if (fd < 0) {
        perror("open");
        return -1;
    }

    uintptr_t base = mmap(NULL, BNN_TAMANO, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (base == MAP_FAILED) {
        perror("mmap");
        close(fd);
        return -1;
    }

    int result = bnn_comprueba(base);
    if (!result) {
        printf("No es un BNN de esta versión\n");
    } else {
        imprime_forma(base);
        uint32_t ocupacion = bnn_espera(base, 1000); // Esperar hasta 1 segundo
        if (ocupacion >= 0) {
            printf("OCUPACION: %u\n", ocupacion);
        }
    }

    munmap((void *)base, BNN_TAMANO);
    close(fd);

    return 0;
}
