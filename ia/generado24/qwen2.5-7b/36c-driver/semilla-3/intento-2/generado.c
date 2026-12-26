#include <stdint.h>
#include "prbs.h"
#include <stdio.h>

double ber_mide(uintptr_t base, uint64_t bits, void (*espera)(uint64_t)) {
    // Borra la cuenta de errores
    prbs_borra_errores(base);
    
    // Pone CTRL.EN a 1
    prbs_pon_ctrl_en(base, PRBS_CTRL_EN_MSK);
    
    // Espera el tiempo en que pasan esos bits
    espera(bits / 7); // Cada bit se transmite en 7 clock cycles
    
    // Pone CTRL.EN a 0
    prbs_borra_errores(base);
    prbs_pon_ctrl_en(base, 0);
    
    // Lee ERRORES y devuelve errores/bits como double
    uint32_t errores = prbs_errores_valor(base);
    return (double)errores / bits;
}

void ber_prueba(uintptr_t base) {
    // Pulsar CTRL.INYECTA cuatro veces
    for(int i = 0; i < 4; ++i) {
        prbs_dispara_ctrl_inyecta(base);
    }
    
    // Comprobar que ERRORES ha subido en 4
    uint32_t errores = prbs_errores_valor(base);
    if(errores != 4) {
        printf("Error: ERRORES no incrementó correctamente. Valor esperado: 4, obtenido: %u\n", errores);
    } else {
        printf("Prueba exitosa: ERRORES incrementó correctamente.\n");
    }
}

void prbs_borra_errores(uintptr_t base) {
    prbs_pon_ctrl_en(base, PRBS_CTRL_INYECTA_MSK); // Borra la cuenta de errores
}

uint32_t prbs_errores_valor(uintptr_t base) {
    return PRBS_REG(base, PRBS_ERRORES_OFS);
}

void prbs_dispara_ctrl_inyecta(uintptr_t base) {
    prbs_pon_ctrl_en(base, PRBS_CTRL_INYECTA_MSK); // Pulsar CTRL.INYECTA
}
