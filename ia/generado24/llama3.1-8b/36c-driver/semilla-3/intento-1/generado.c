#include <stdint.h>
#include "sw/prbs.h"

double ber_mide(uintptr_t base, uint64_t bits, void (*espera)(uint64_t)) {
    // Poner CTRL.EN a 0 para borrar la cuenta de errores
    prbs_pon_ctrl_en(base, 0);
    
    // Esperar el tiempo que pasan los bits (lo calcula el llamador)
    espera(bits);
    
    // Leer ERRORES
    uint32_t errores = prbs_errores_valor(base);
    
    // Devolver errores/bits como double
    return (double)errores / bits;
}

void ber_prueba(uintptr_t base) {
    // Poner CTRL.INYECTA a 1 cuatro veces para inyectar errores
    for (int i = 0; i < 4; i++) {
        prbs_pon_ctrl_inyecta(base, 1);
        // Esperar un poco para que se detecten los errores
        usleep(10000); // 10 ms
    }
    
    // Comprobar que ERRORES ha subido en 4
    uint32_t errores = prbs_errores_valor(base);
    if (errores != 4) {
        printf("Error: ERRORES no ha subido a 4\n");
    }
}
