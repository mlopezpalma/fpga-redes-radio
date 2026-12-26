#include <stdio.h>
#include <stdint.h>
#include <unistd.h>
#include <sys/mman.h>
#include <fcntl.h>
#include <string.h>
#include "bnn.h"

int bnn_espera(uintptr_t base, unsigned ms) {
    uint32_t estado;
    for (unsigned i = 0; i < ms * 1000; ++i) { // 1 ms = 1000 loop
        estado = BNN_REG(base, BNN_ESTADO_OFS);
        if ((estado & BNN_ESTADO_RES_MSK) == 0) {
            return (estado & BNN_ESTADO_DESB_MSK) ? -2 : BNN_OCUPACION_VALOR(base);
        }
        usleep(1); // Espera 1 microsegundo
    }
    return -1;
}

void bnn_borra_estado_res(uintptr_t base) {
    BNN_REG(base, BNN_ESTADO_OFS) = BNN_PON(BNN_ESTADO_RES_MSK, 1);
}

uint32_t bnn_forma_n0(uintptr_t base) {
    return BNN_CAMPO(BNN_REG(base, BNN_FORMA_OFS), BNN_FORMA_N0_POS);
}

uint32_t bnn_forma_n1(uintptr_t base) {
    return BNN_CAMPO(BNN_REG(base, BNN_FORMA_OFS), BNN_FORMA_N1_POS);
}

uint32_t bnn_forma_n2(uintptr_t base) {
    return BNN_CAMPO(BNN_REG(base, BNN_FORMA_OFS), BNN_FORMA_N2_POS);
}

int main() {
    int fd = open("/dev/uio0", O_RDWR);
    if (fd < 0) {
        perror("open");
        return -1;
    }
    void *base = mmap(NULL, BNN_TAMANO, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (base == MAP_FAILED) {
        perror("mmap");
        close(fd);
        return -1;
    }

    int id = bnn_comprueba((uintptr_t)base);
    if (id < 0) {
        printf("No es un BNN\n");
    } else {
        printf("Es un BNN con ID: %x\n", id);

        uint32_t n0 = bnn_forma_n0((uintptr_t)base);
        uint32_t n1 = bnn_forma_n1((uintptr_t)base);
        uint32_t n2 = bnn_forma_n2((uintptr_t)base);

        printf("Forma: N0=%d, N1=%d, N2=%d\n", n0, n1, n2);

        int ocupacion = bnn_espera((uintptr_t)base, 500);
        if (ocupacion == -1) {
            printf("Tiempo expirado.\n");
        } else if (ocupacion == -2) {
            printf("Desbordamiento de FIFO.\n");
        } else {
            printf("Ocupación del FIFO: %d\n", ocupacion);
        }
    }

    munmap(base, BNN_TAMANO);
    close(fd);

    return 0;
}
