/* 21a-pwm-axil: ejemplo. Cuatro canales al 0, 25, 50 y 75 % a 1 kHz
 * con un reloj de 100 MHz: (PRESC+1)(PERIODO+1) = 100 000 = 2 x 50 000.
 * En Linux (Kria, DE10-Nano) mapea la ventana con /dev/mem; sin sistema
 * operativo, PWM_BASE es la dirección del diseño de bloques.
 * No se ha ejecutado en una placa: comprobar en la placa. */
#include <stdio.h>
#include "pwm.h"

#ifndef PWM_BASE
#define PWM_BASE 0xA0000000u    /* M_AXI_HPM0_FPD de la Kria (kv260_bd.tcl) */
#endif

#ifdef __linux__
#include <fcntl.h>
#include <sys/mman.h>
#include <unistd.h>
static uintptr_t ventana(void)
{
    int fd = open("/dev/mem", O_RDWR | O_SYNC);
    if (fd < 0)
        return 0;
    void *p = mmap(0, 4096, PROT_READ | PROT_WRITE, MAP_SHARED, fd, PWM_BASE);
    close(fd);
    return p == MAP_FAILED ? 0 : (uintptr_t)p;
}
#else
static uintptr_t ventana(void) { return PWM_BASE; }
#endif

int main(void)
{
    uintptr_t base = ventana();
    if (!base || pwm_inicia(base, 1, 49999) != 0) {
        puts("periférico no encontrado");
        return 1;
    }
    for (unsigned c = 0; c < 4; c++)
        pwm_trabajo(base, c, (uint16_t)(c * 12500u));   /* 0, 25, 50, 75 % */
    for (int k = 0; k < 5; k++)
        printf("periodo %d: %u lecturas de ESTADO\n", k, pwm_espera_fin(base));
    return 0;
}
