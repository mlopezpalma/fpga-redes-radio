#include <stdio.h>
#include <stdint.h>
#include <unistd.h>
#include <sys/mman.h>
#include <fcntl.h>
#include <string.h>

#define BNN_TAMANO 0x20u
#define BNN_ID 0x56A00100u

#define BNN_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define BNN_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define BNN_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

int bnn_comprueba(uintptr_t base);
uint32_t bnn_forma_n0(uintptr_t base);
uint32_t bnn_forma_n1(uintptr_t base);
uint32_t bnn_forma_n2(uintptr_t base);
uint32_t bnn_ctrl_irq_en(uintptr_t base);
void bnn_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t bnn_estado_res(uintptr_t base);
void bnn_borra_estado_res(uintptr_t base);
uint32_t bnn_estado_desb(uintptr_t base);
void bnn_borra_estado_desb(uintptr_t base);
uint32_t bnn_estado_listo(uintptr_t base);
uint32_t bnn_ocupacion_valor(uintptr_t base);

int bnn_espera(uintptr_t base, unsigned ms) {
    uint32_t desb = BNN_ESTADO_DESB_MSK;
    uint32_t res = 0;

    struct timespec start, now;
    clock_gettime(CLOCK_REALTIME, &start);
    do {
        nanosleep(&now, NULL); // Sleep for 1ms
        res = BNN_REG(base, BNN_ESTADO_OFS) & BNN_ESTADO_RES_MSK;
        if (res) {
            return BNN_OCUPACION_VALOR_MSK & BNN_REG(base, BNN_OCUPACION_OFS);
        }
    } while ((BNN_REG(base, BNN_ESTADO_OFS) & desb) == 0 && ms-- > 0);

    if (ms == 0) {
        return -1;
    }

    bnn_borra_estado_res(base);
    if (BNN_REG(base, BNN_ESTADO_OFS) & BNN_ESTADO_DESB_MSK) {
        return -2;
    }

    return res;
}

void imprime_forma(uintptr_t base) {
    uint32_t n0 = BNN_FORMA_N0_POS < 8 ? (BNN_REG(base, BNN_FORMA_OFS) & BNN_FORMA_N0_MSK) : 0;
    uint32_t n1 = BNN_FORMA_N1_POS < 8 ? ((BNN_REG(base, BNN_FORMA_OFS) >> BNN_FORMA_N1_POS) & BNN_FORMA_N1_MSK) : 0;
    uint32_t n2 = BNN_FORMA_N2_POS < 8 ? ((BNN_REG(base, BNN_FORMA_OFS) >> BNN_FORMA_N2_POS) & BNN_FORMA_N2_MSK) : 0;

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
