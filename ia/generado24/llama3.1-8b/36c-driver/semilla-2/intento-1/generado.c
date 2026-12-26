#include "sw/prbs.h"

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
    // Pulsa CTRL.INYECTA cuatro veces
    for (int i = 0; i < 4; ++i) {
        prbs_dispara_ctrl_inyecta(base);
    }

    // Comprobar que ERRORES ha subido en 4
    uint32_t errores_anterior = prbs_errores_valor(base);
    for (int i = 0; i < 4; ++i) {
        prbs_dispara_ctrl_inyecta(base);
        uint32_t errores_posterior = prbs_errores_valor(base);
        if (errores_posterior - errores_anterior != 1) {
            // Error: ERRORES no ha subido en 1
            return;
        }
        errores_anterior = errores_posterior;
    }
}
