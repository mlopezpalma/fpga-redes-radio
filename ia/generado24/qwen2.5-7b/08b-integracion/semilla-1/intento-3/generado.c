#include <fcntl.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/mman.h>
#include <unistd.h>
#include <stdint.h>
#define _GNU_SOURCE

#include "producto_q.h"

uint32_t producto_q_y_valor(uintptr_t base) {
    return PRODUCTO_Q_REG(base, PRODUCTO_Q_Y_OFS);
}

int16_t producto_q15(uintptr_t base, int16_t a, int16_t b) {
    uint32_t addr = PRODUCTO_Q_REG(base, PRODUCTO_Q_A_OFS);
    uint32_t val_a = (a << 15) | ((a >> 15) & 1); // Q1.15
    producto_q_pon_a_valor(base, val_a);

    addr = PRODUCTO_Q_REG(base, PRODUCTO_Q_B_OFS);
    uint32_t val_b = (b << 15) | ((b >> 15) & 1); // Q1.15
    producto_q_pon_b_valor(base, val_b);

    producto_q_pon_ctrl_en(base, 1); // Activar el cálculo

    while (!(PRODUCTO_Q_REG(base, PRODUCTO_Q_CTRL_OFS) & (1 << 0))) {
        continue;
    }

    return (int16_t)(producto_q_y_valor(base) >> 15);
}

void producto_q_comprueba(uintptr_t base) {
    if (PRODUCTO_Q_ID(base) != PRODUCTO_Q_ID_RESET) {
        printf("No es un producto_q\n");
        exit(1);
    }
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s <base>\n", argv[0]);
        return 1;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    producto_q_comprueba(base);

    int fd = open("/dev/mem", O_RDWR | O_SYNC);
    if (fd == -1) {
        perror("open");
        return 1;
    }

    void *addr = mmap(NULL, PRODUCTO_Q_TAMANO, PROT_READ | PROT_WRITE, MAP_SHARED, fd, base);
    if (addr == MAP_FAILED) {
        perror("mmap");
        close(fd);
        return 1;
    }
    close(fd);

    int coinciden = 0;
    for (int i = 0; i < 1000; ++i) {
        int16_t a = (rand_r(&i) % 32768 - 16384);
        int16_t b = (rand_r(&i) % 32768 - 16384);
        int16_t res_hw = producto_q15(base, a, b);
        int16_t res_sw = (int16_t)((a * b + 0x8000) >> 15);

        if (res_hw == res_sw) {
            ++coinciden;
        }
    }

    printf("Coincidentes: %d\n", coinciden);
    munmap(addr, PRODUCTO_Q_TAMANO);
    return 0;
}
