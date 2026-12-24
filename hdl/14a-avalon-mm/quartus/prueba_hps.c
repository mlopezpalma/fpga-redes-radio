/* Prueba de 14a-avalon-mm desde el Linux del HPS de la DE10-Nano.
 * El componente cuelga del puente ligero HPS-FPGA: BASE_LW es el comienzo
 * del puente y DESPL, la dirección que le asigne Platform Designer.
 * Compilar en la placa: gcc -O2 -o prueba prueba_hps.c   (ejecutar como root)
 * No se ha ejecutado aquí: comprobar en la placa. */
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

#define BASE_LW 0xFF200000u        /* puente ligero (a verificar en el TRM) */
#define DESPL   0x0u               /* dirección del componente */
#define VENTANA 0x1000u

enum { ID, ESTADO, DIVIDENDO, DIVISOR, COCIENTE, RESTO };

static double ns(struct timespec a, struct timespec b)
{
    return (b.tv_sec - a.tv_sec) * 1e9 + (b.tv_nsec - a.tv_nsec);
}

int main(void)
{
    int fd = open("/dev/mem", O_RDWR | O_SYNC);
    if (fd < 0) { perror("/dev/mem"); return 1; }
    volatile uint32_t *p = mmap(NULL, VENTANA, PROT_READ | PROT_WRITE,
                                MAP_SHARED, fd, BASE_LW + DESPL);
    if (p == MAP_FAILED) { perror("mmap"); return 1; }
    printf("ID = 0x%08x (debe ser 0x14a00100)\n", (unsigned)p[ID]);

    p[DIVIDENDO] = 100;
    p[DIVISOR] = 7;                  /* lanza la división */
    printf("100 / 7 = %u, resto %u\n", (unsigned)p[COCIENTE], (unsigned)p[RESTO]);

    enum { N = 1000000 };
    volatile uint32_t d = 7;         /* volatile: que el compilador no la quite */
    uint32_t s1 = 0, s2 = 0;
    struct timespec t0, t1, t2;
    clock_gettime(CLOCK_MONOTONIC, &t0);
    for (uint32_t i = 0; i < N; i++) {
        p[DIVIDENDO] = 4000000000u - i;
        p[DIVISOR] = d + (i & 255);
        s1 += p[COCIENTE];           /* el puente espera mientras divide */
    }
    clock_gettime(CLOCK_MONOTONIC, &t1);
    for (uint32_t i = 0; i < N; i++)
        s2 += (4000000000u - i) / (d + (i & 255));
    clock_gettime(CLOCK_MONOTONIC, &t2);
    printf("FPGA: %.1f ns por división; ARM: %.1f ns; %s\n",
           ns(t0, t1) / N, ns(t1, t2) / N, s1 == s2 ? "iguales" : "DISTINTOS");
    munmap((void *)p, VENTANA);
    close(fd);
    return 0;
}
