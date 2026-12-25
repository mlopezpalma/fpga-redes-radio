#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include "producto_q.h"

int16_t producto_q15(uintptr_t base, int16_t a, int16_t b) {
    uint32_t forma_w = producto_q_forma_w(base);
    if (forma_w != 0x00000F10u) {
        printf("Error: Formato no válido\n");
        exit(1);
    }
    
    int16_t valor_a = producto_q_a_valor(base);
    int16_t valor_b = producto_q_b_valor(base);
    
    uint32_t y = (uint32_t)((int64_t)a * b + 0x8000) >> 15;
    
    if (y > 32767)
        y = 32767;
    else if ((int)y < -32768)
        y = -32768;
    
    producto_q_pon_y_valor(base, (uint16_t)y);
    
    return (int16_t)y;
}

int main(int argc, char **argv) {
    if (argc != 2) {
        printf("Error: Faltan argumentos\n");
        exit(1);
    }
    
    uintptr_t base = strtoul(argv[1], NULL, 16);
    
    int id = producto_q_comprueba(base);
    if (id == -1) {
        printf("Error: No se encontró un producto_q de esta versión\n");
        exit(1);
    }
    
    producto_q_pon_ctrl_en(base, 1u);
    
    srand(1); // Semilla fija
    
    int coinciden = 0;
    for (int i = 0; i < 1000; i++) {
        int16_t a = rand() % 32768 - 16384;
        int16_t b = rand() % 32768 - 16384;
        
        uint32_t y_c = (uint32_t)((int64_t)a * b + 0x8000) >> 15;
        
        if (y_c > 32767)
            y_c = 32767;
        else if ((int)y_c < -32768)
            y_c = -32768;
        
        producto_q_pon_a_valor(base, a);
        producto_q_pon_b_valor(base, b);
        
        int16_t y_p = producto_q_y_valor(base);
        
        if (y_c == y_p) {
            coinciden++;
        }
    }
    
    printf("Coincidencias: %d\n", coinciden);
    
    return 0;
}
