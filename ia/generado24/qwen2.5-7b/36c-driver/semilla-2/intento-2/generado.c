#include <stdint.h>
#include "prbs.h"
#include <stdio.h>

double ber_mide(uintptr_t base, uint64_t bits, void (*espera)(uint64_t)) {
    // Borrar la cuenta de errores y habilitar el generador
    prbs_borra_errores(base);
    prbs_pon_ctrl_en(base, 1);

    // Esperar el tiempo necesario para que pasen los bits
    espera(bits * 8); // Suponiendo que cada bit lleva un ciclo

    // Borrar la cuenta de errores y deshabilitar el generador
    prbs_borra_errores(base);
    prbs_pon_ctrl_en(base, 0);

    // Leer el valor actual de ERRORES
    uint32_t errores = prbs_errores_valor(base);

    return (double)errores / bits;
}

void ber_prueba(uintptr_t base) {
    // Habilitar la inyección de errores cuatro veces y comprobar que los errores se incrementan en 4
    for (int i = 0; i < 4; ++i) {
        prbs_pon_ctrl_inyecta(base, 1);
        prbs_dispara_ctrl_inyecta(base);
        uint32_t errores = prbs_errores_valor(base);
        if (errores != i + 1) {
            // Comprobar que el valor esperado es correcto
            printf("Error: ERRORES debería ser %d pero es %u\n", i + 1, errores);
        }
    }

    // Deshabilitar la inyección de errores
    prbs_pon_ctrl_inyecta(base, 0);
}
