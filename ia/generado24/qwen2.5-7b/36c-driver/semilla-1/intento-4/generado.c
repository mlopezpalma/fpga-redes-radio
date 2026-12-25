#include <stdint.h>
#include <stdio.h>

// Funciones necesarias

void prbs_pon_prbs_ctrl_en(uintptr_t base, uint32_t v) {
    PRBS_REG(base, PRBS_CTRL_OFS) = (PRBS_REG(base, PRBS_CTRL_OFS) & ~PRBS_CTRL_EN_MSK) | (v << PRBS_CTRL_EN_POS);
}

void prbs_dispara_ctrl_inyecta(uintptr_t base) {
    prbs_pon_prbs_ctrl_inyecta(base, 1u);
}

uint32_t prbs_errores_valor(uintptr_t base) {
    return PRBS_REG(base, PRBS_ERRORES_OFS);
}

double ber_mide(void *base, uint64_t bits, void (*espera)(uint64_t)) {
    uintptr_t b = (uintptr_t)base;
    
    // Borra la cuenta de errores y el estado del control
    prbs_borra_ctrl_en(b);
    prbs_dispara_ctrl_inyecta(b);

    // Habilita el generador PRBS7
    prbs_pon_prbs_ctrl_en(b, 1u);
    
    // Espera el tiempo necesario para que pasen los bits
    espera(bits * 8 / 56); // 56 es la velocidad nominal de los bits en PRBS7

    // Lee ERRORES y calcula la tasa de error de bit
    uint32_t errores = prbs_errores_valor(b);
    return (double)errores / bits;
}

void ber_prueba(void *base) {
    uintptr_t b = (uintptr_t)base;

    // Borra la cuenta de errores y el estado del control
    prbs_borra_ctrl_en(b);
    prbs_dispara_ctrl_inyecta(b);

    // Habilita el generador PRBS7
    prbs_pon_prbs_ctrl_en(b, 1u);

    // Dispara cuatro veces el INYECTA para generar errores conocidos
    for (int i = 0; i < 4; ++i) {
        prbs_dispara_ctrl_inyecta(b);
    }

    // Espera un poco más para asegurarse de que se cuentan los errores
    espera(1);

    // Comprueba que ERRORES ha subido en 4
    uint32_t errores = prbs_errores_valor(b);
    if (errores != 4) {
        printf("Error: ERRORES debe ser 4, es %u\n", errores);
    }
}

void prbs_borra_ctrl_en(uintptr_t base) {
    prbs_pon_prbs_ctrl_en(base, 0u);
}
