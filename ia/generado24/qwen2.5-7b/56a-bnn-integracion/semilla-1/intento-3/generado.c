#include <stdint.h>
#include <stdio.h>
#include <unistd.h>

#include "bnn.h"

int bnn_espera(uintptr_t base, unsigned ms) {
    uint32_t inicio = 0;
    while (1) {
        if ((BNN_REG(base, BNN_ESTADO_OFS) & BNN_ESTADO_RES_MSK)) {
            if (!inicio)
                inicio = ms;
            bnn_borra_estado_res(base);
            return BNN_REG(base, BNN_OCUPACION_OFS) & BNN_OCUPACION_VALOR_MSK;
        }
        if (BNN_REG(base, BNN_ESTADO_OFS) & BNN_ESTADO_DESB_MSK) {
            bnn_borra_estado_desb(base);
            return -2;
        }
        if ((ms -= 10) == 0)
            return -1;
        usleep(1000); // Asegurando la declaración explícita de usleep
    }
}

void imprime_forma(uintptr_t base) {
    uint32_t forma = BNN_REG(base, BNN_FORMA_OFS);
    printf("FORMA: N0=0x%08X, N1=0x%08X, N2=0x%08X\n",
           BNN_CAMPO(forma, BNN_FORMA_N0),
           BNN_CAMPO(forma, BNN_FORMA_N1),
           BNN_CAMPO(forma, BNN_FORMA_N2));
}

int main() {
    #ifdef __linux__
    #include <sys/mman.h>
    #endif

    uintptr_t base = (uintptr_t) mmap(NULL, 4096, PROT_READ | PROT_WRITE, MAP_SHARED, 3, 0);
    if (base == (uintptr_t)-1) {
        perror("mmap");
        return 1;
    }

    int result = bnn_comprueba(base);
    if (!result)
        printf("No hay un BNN en esta base\n");

    imprime_forma(base);

    // Simulación de datos
    for (int i = 0; i < 5; ++i) {
        uint32_t ocupacion = bnn_espera(base, 10);
        if (ocupacion >= 0)
            printf("OCUPACION: %d\n", ocupacion);
        else if (ocupacion == -1)
            printf("Tiempo agotado esperando resultados.\n");
        else
            printf("Desbordamiento de FIFO.\n");
    }

    munmap((void *)base, 4096);
    return 0;
}
