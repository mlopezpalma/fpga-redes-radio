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
    
    produto_q_pon_a_valor(base, a);
    produto_q_pon_b_valor(base, b);
    
    int32_t y = (int64_t)a * b + 0x8000;
    
    if (y > (1 << 15))
        y = (1 << 15) - 1;
    else if (y < -(1 << 15))
        y = -(1 << 15);
    
    producto_q_pon_y_valor(base, (uint16_t)(y >> 15));
    
    return (int16_t)(y >> 15);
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
        
        int32_t y_c = (int64_t)a * b + 0x8000;
        
        if (y_c > (1 << 15))
            y_c = (1 << 15) - 1;
        else if (y_c < -(1 << 15))
            y_c = -(1 << 15);
        
        producto_q_pon_a_valor(base, a);
        produto_q_pon_b_valor(base, b);
        
        int16_t y_p = producto_q_y_valor(base);
        
        if ((int)y_c == (int)y_p) {
            coinciden++;
        }
    }
    
    printf("Coincidencias: %d\n", coinciden);
    
    return 0;
}
