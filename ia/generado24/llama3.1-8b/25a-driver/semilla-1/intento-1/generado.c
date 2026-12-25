#include <stdint.h>
#include "sigma_delta.h"

// Comprueba si hay una sigma_delta en base con ID correcto
int sd_comprueba(uintptr_t base) {
    uint32_t id = SIGMA_DELTA_REG(base, SIGMA_DELTA_ID_OFS);
    return (id == SIGMA_DELTA_ID_RESET) ? 0 : -1;
}

// Pone CTRL.EN a 1
void sd_inicia(uintptr_t base) {
    if (sd_comprueba(base) != 0) {
        // No hay una sigma_delta en esta base, no hacer nada
        return;
    }
    uint32_t ctrl = SIGMA_DELTA_REG(base, SIGMA_DELTA_CTRL_OFS);
    ctrl |= SIGMA_DELTA_PON(SIGMA_DELTA_CTRL_EN_POS, 1);
    SIGMA_DELTA_REG(base, SIGMA_DELTA_CTRL_OFS) = ctrl;
}

// Escribe la muestra en MUESTRA
void sd_pon(uintptr_t base, int16_t x) {
    uint32_t muestra = (uint32_t)x & SIGMA_DELTA_MUESTRA_VALOR_MSK;
    SIGMA_DELTA_REG(base, SIGMA_DELTA_MUESTRA_OFS) = muestra;
}

// Recorre una tabla de un periodo llamando a espera() entre muestras
void sd_tono(uintptr_t base, const int16_t *tabla, int n, void (*espera)(void)) {
    uint32_t orden = SIGMA_DELTA_REG(base, SIGMA_DELTA_ORDEN_OFS);
    for (int i = 0; i < n; ++i) {
        sd_pon(base, tabla[i]);
        espera();
        // Actualizar el orden para que se ejecute la siguiente muestra
        orden++;
        if (orden > SIGMA_DELTA_ORDEN_VALOR_MSK) {
            orden = 0;
        }
        SIGMA_DELTA_REG(base, SIGMA_DELTA_ORDEN_OFS) = orden;
    }
}
