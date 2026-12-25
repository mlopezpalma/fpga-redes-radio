#include <stdint.h>
#include "sw/prbs.h"
#include <stdio.h>
#include <unistd.h> // Agregué la inclusión de unistd.h

double ber_mide(uintptr_t base, uint64_t bits, void (*espera)(uint64_t)) {
    // Poner CTRL.EN a 0 (borra la cuenta)
    prbs_pon_ctrl_en(base, 0);

    // Esperar el tiempo en que pasan esos bits
    espera(bits);

    // Leer ERRORES
    uint32_t errores = prbs_errores_valor(base);

    // Devolver errores/bits como double
    return (double)errores / bits;
}

void ber_prueba(uintptr_t base) {
    // Pulsar CTRL.INYECTA cuatro veces
    for (int i = 0; i < 4; i++) {
        prbs_dispara_ctrl_inyecta(base);
    }

    // Comprobar que ERRORES ha subido en 4
    uint32_t errores_inicial = prbs_errores_valor(base);
    usleep(100000); // Esperar un poco para asegurarnos de que la cuenta esté actualizada
    uint32_t errores_final = prbs_errores_valor(base);

    if (errores_final - errores_inicial != 4) {
        printf("Error: ERRORES no ha subido en 4\n");
    }
}
