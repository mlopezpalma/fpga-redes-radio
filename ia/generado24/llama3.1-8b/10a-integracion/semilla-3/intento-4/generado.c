#ifndef ORDENA_H
#define ORDENA_H
#include <stdint.h>

#define ORDENA_TAMANO 0x10u
#define ORDENA_ID 0x10A00100u

/* ID: Identificador: 10A, versión 1.0 */
#define ORDENA_ID_OFS 0x00u
#define ORDENA_ID_RESET 0x10A00100u

/* FORMA: Forma de la red */
#define ORDENA_FORMA_OFS 0x04u
#define ORDENA_FORMA_RESET 0x00000808u
#define ORDENA_FORMA_N_POS 0u
#define ORDENA_FORMA_N_MSK 0x000000FFu
#define ORDENA_FORMA_W_POS 8u
#define ORDENA_FORMA_W_MSK 0x0000FF00u

/* acceso: base es la dirección del periférico para el procesador */
#define ORDENA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ORDENA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ORDENA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un ordena de esta versión; -1 si no */
int ordena_comprueba(uintptr_t base);
uint32_t ordena_forma_n(uintptr_t base);
uint32_t ordena_forma_w(uintptr_t base);

#endif

#include <stdio.h>
#include <stdlib.h>

#define BASE (uintptr_t)0x10000000  // Definir la base como una constante
#define ORDENA_ID_RESET_VALUE 0x10A00100u  // Definir el valor de ORDENA_RESET

int main() {
    // Comprueba si hay un ordena en la base dada
    int resultado = ordena_comprueba(BASE);
    if (resultado != 0) {
        printf("No se encontró un ordena en la base /dev/mem\n");
        return 1;
    }

    // Lee FORMA.N y FORMA.W de la base
    uint32_t forma_n = ordena_forma_n(BASE);
    uint32_t forma_w = ordena_forma_w(BASE);

    // Calcula el tamaño en bytes de cada palabra del flujo
    printf("Tamaño de cada palabra: %u bytes\n", (forma_n * forma_w) / 8);

    // Prepara los vectores para el DMA
    uint64_t b[64];
    for (int i = 0; i < 64; i++) {
        b[i] = ORDENA_PON(ORDENA_ID_OFS, ORDENA_ID_RESET_VALUE);
    }

    return 0;
}
