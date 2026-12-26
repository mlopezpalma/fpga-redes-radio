#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <fcntl.h>
#include <sys/mman.h>
#include "producto_q.h"

int16_t producto_q15(uintptr_t base, int16_t a, int16_t b) {
    uint32_t y;
    // Poner A
    *(volatile uint32_t *)(base + PRODUCTO_Q_A_OFS) = (uint32_t)a << 15 | ((uint32_t)b >> 3);
    // Poner B
    *(volatile uint32_t *)(base + PRODUCTO_Q_B_OFS) = (uint32_t)a << 15 | ((uint32_t)b >> 3);
    // Activar el cálculo
    producto_q_pon_ctrl_en(base, 1);
    // Esperar a que se complete (no se espera aquí en este ejemplo)
    y = *(volatile uint32_t *)(base + PRODUCTO_Q_Y_OFS) & 0x7FFF; // Devolver con signo
    return y;
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s <base>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    uintptr_t base = strtoul(argv[1], NULL, 16);
    int fd = open("/dev/mem", O_RDWR | O_SYNC);
    if (fd == -1) {
        perror("open /dev/mem");
        exit(EXIT_FAILURE);
    }

    void *mmap_base = mmap(NULL, PRODUCTO_Q_TAMANO, PROT_READ | PROT_WRITE, MAP_SHARED, fd, base);
    if (mmap_base == MAP_FAILED) {
        perror("mmap");
        close(fd);
        exit(EXIT_FAILURE);
    }

    // Comprobar ID
    uint32_t id = producto_q_reg(mmap_base + PRODUCTO_Q_ID_OFS);
    if (id != PRODUCTO_Q_ID_RESET) {
        fprintf(stderr, "ID incorrecto: %08X\n", id);
        goto cleanup;
    }

    // Habilitar el cálculo
    producto_q_pon_ctrl_en(base, 1);

    int coinciden = 0;
    for (int i = 0; i < 1000; ++i) {
        uint32_t w = rand() & 0x7FFF;
        uint32_t f = rand() & 0x0F;
        *(volatile uint32_t *)(base + PRODUCTO_Q_A_OFS) = (w << 15) | (f >> 3);
        *(volatile uint32_t *)(base + PRODUCTO_Q_B_OFS) = (w << 15) | (f >> 3);

        int16_t y_c = producto_q15(base, w, f);
        uint32_t y_h = producto_q_y_valor(mmap_base);

        if (y_c == (int16_t)(y_h & 0x7FFF)) {
            ++coinciden;
        }
    }

    printf("Coincidentes: %d\n", coinciden);

cleanup:
    munmap(mmap_base, PRODUCTO_Q_TAMANO);
    close(fd);
    return 0;
}
