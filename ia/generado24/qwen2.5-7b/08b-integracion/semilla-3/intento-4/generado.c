#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <fcntl.h>
#include <sys/mman.h>
#include "producto_q.h"

int16_t producto_q15(uintptr_t base, int16_t a, int16_t b) {
    uint32_t y;
    uintptr_t fd;

    if ((fd = open("/dev/mem", O_RDWR | O_SYNC)) == -1) {
        perror("open /dev/mem");
        return -1;
    }

    void *addr = mmap(0, PRODUCTO_Q_TAMANO, PROT_READ | PROT_WRITE, MAP_SHARED, fd, base);
    if (addr == MAP_FAILED) {
        perror("mmap");
        close(fd); // Asegurarse de cerrar el descriptor de archivo si ocurre un error
        return -1;
    }

    producto_q_pon_ctrl_en(base, 1); // Habilitar el proceso
    producto_q_pon_a_valor(base, a);
    producto_q_pon_b_valor(base, b);

    y = producto_q_y_valor(base);

    munmap(addr, PRODUCTO_Q_TAMANO);
    close(fd); // Cerrar el descriptor de archivo

    return (int16_t)y;
}

void producto_q_comprueba(uintptr_t base) {
    if (!PRODUCTO_Q_REG(base, PRODUCTO_Q_ID_OFS)) {
        printf("No se encontró el periférico en la dirección 0x%lx\n", base);
        exit(EXIT_FAILURE);
    }
}

int main(int argc, char *argv[]) {
    uintptr_t base = strtoul(argv[1], NULL, 16);
    int16_t a, b;
    uint32_t y_c, y_h;
    int coinciden = 0;

    producto_q_comprueba(base);

    srand(1); // Semilla para la generación aleatoria
    for (int i = 0; i < 1000; ++i) {
        a = rand() % 32768 - 16384;
        b = rand() % 32768 - 16384;

        y_c = (int16_t)((int32_t)a * (int32_t)b >> 15); // Cálculo en C
        if ((y_h = producto_q15(base, a, b)) == INT16_MIN || y_h == INT16_MAX) { // Redondeo al par y saturación
            y_h = (a * b + (1 << 14)) >> 15;
        }

        if (y_c == y_h) {
            ++coinciden;
        }
    }

    printf("Coincidentes: %d\n", coinciden);
    return 0;
}
