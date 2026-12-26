#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <sys/mman.h>  // Añade esta línea para declarar las funciones mmap y munmap

// Declaraciones de las funciones necesarias
void neurona_pon_m0_valor(uintptr_t base, uint32_t v);
void neurona_pon_desp_valor(uintptr_t base, uint32_t v);
int neurona_comprueba(uintptr_t base);

int neurona_programa(uintptr_t base, double M) {
    uint32_t m0 = 0;
    int desp = 63;

    if (M >= pow(2, 15)) return -1; // M ≥ 2^15

    frexp(M, &desp);
    while (desp > 63) {
        M *= 2;
        desp--;
    }
    while (desp < 1) {
        M /= 2;
        desp++;
    }

    if (desp < 1 || desp > 63) return -1; // desp cae fuera de 1 a 63

    m0 = (uint32_t)(M * pow(2, 15));

    if (m0 >= 0x8000 && m0 <= 0xFFFF) {
        neurona_pon_m0_valor(base, m0);
        neurona_pon_desp_valor(base, desp);
        return 0;
    } else {
        return -1; // m0 fuera de rango
    }
}

int main() {
    uintptr_t base = (uintptr_t)mmap(NULL, NEURONA_TAMANO, PROT_READ | PROT_WRITE, MAP_SHARED, 3, 0); // Simulación del mapa
    if (base == (uintptr_t)-1) {
        perror("mmap");
        return -1;
    }

    if (neurona_comprueba(base) != 0) {
        printf("No es una neurona válida.\n");
        return -1;
    }

    int result = neurona_programa(base, 3.456);
    if (result == 0) {
        uint32_t m0 = NEURONA_REG(base, NEURONA_M0_OFS);
        uint32_t desp = NEURONA_REG(base, NEURONA_DESP_OFS);
        printf("Neurona programada correctamente con m0: %u y desp: %d\n", 
               m0, desp);
    } else {
        printf("No se pudo programar la neurona.\n");
    }

    // Liberar el mapa
    munmap((void*)base, NEURONA_TAMANO);

    return 0;
}
