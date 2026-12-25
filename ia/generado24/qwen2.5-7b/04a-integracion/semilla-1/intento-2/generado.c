#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/mman.h>
#include <unistd.h>

#include "ganancia_q.h"

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <base_address>\n", argv[0]);
        return EXIT_FAILURE;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    int fd = open("/dev/mem", O_RDWR | O_SYNC);

    if (fd == -1) {
        perror("open /dev/mem");
        return EXIT_FAILURE;
    }

    void *mem = mmap(NULL, GANANCIA_Q_TAMANO, PROT_READ | PROT_WRITE, MAP_SHARED, fd, base);
    if (mem == MAP_FAILED) {
        perror("mmap");
        close(fd);
        return EXIT_FAILURE;
    }

    int res = ganancia_q_comprueba(base);
    if (res != 0) {
        printf("Ganancia Q found at address %p\n", mem);
    } else {
        printf("No Ganancia Q found at address %p\n", mem);
        goto cleanup;
    }

    // Set round mode to even and saturation
    uint32_t ctrl = GANANCIA_Q_REG(mem, GANANCIA_Q_CTRL_OFS);
    ctrl = GANANCIA_Q_PON(GANANCIA_Q_CTRL_MODO_POS, 0x1) | GANANCIA_Q_PON(GANANCIA_Q_CTRL_SAT_POS, 1);
    GANANCIA_Q_pon_ctrl(mem, ctrl);

    // Set gain to 0.5 (Q1.15)
    uint32_t b = GANANCIA_Q_REG(mem, GANANCIA_Q_B_OFS);
    b = ((uint32_t)(0x7FFF >> 16) << GANANCIA_Q_B_VALOR_POS) & GANANCIA_Q_B_VALOR_MSK;
    GANANCIA_Q_pon_b(mem, b);

    // Enable overflow interrupt
    ctrl |= GANANCIA_Q_PON(GANANCIA_Q_CTRL_IRQ_EN_POS, 1);
    GANANCIA_Q_pon_ctrl(mem, ctrl);

cleanup:
    if (mem != MAP_FAILED) {
        munmap(mem, GANANCIA_Q_TAMANO);
    }
    close(fd);

    return EXIT_SUCCESS;
}
