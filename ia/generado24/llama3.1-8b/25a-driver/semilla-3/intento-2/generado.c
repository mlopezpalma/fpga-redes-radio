#include "sigma_delta.h"

int sd_inicia(uintptr_t base) {
    uint32_t id = SIGMA_DELTA_REG(base, SIGMA_DELTA_ID_OFS);
    if (id == SIGMA_DELTA_ID_RESET) {
        // Comprobamos que el ID es correcto
        if (sigma_delta_comprueba(base) != 0) {
            return -1; // No encontramos la IP sigma_delta de esta versión
        }
        
        // Poner CTRL.EN a 1 para iniciar el proceso de muestreo
        uint32_t ctrl = SIGMA_DELTA_REG(base, SIGMA_DELTA_CTRL_OFS);
        ctrl |= (1u << SIGMA_DELTA_CTRL_EN_POS); // Correcto uso de la macro
        sigma_delta_pon_ctrl_en(base, ctrl);
    }
    
    return 0;
}

void sd_pon(uintptr_t base, int16_t x) {
    // Escribimos la muestra en MUESTRA (complemento a 2 en los 16 bits bajos)
    uint32_t muestra = SIGMA_DELTA_REG(base, SIGMA_DELTA_MUESTRA_OFS);
    muestra &= ~SIGMA_DELTA_MUESTRA_VALOR_MSK; // Borrar el valor anterior
    muestra |= ((uint16_t)(x & 0xFFFF) << SIGMA_DELTA_MUESTRA_VALOR_POS); // Correcto uso de la macro
    sigma_delta_pon_muestra_valor(base, muestra);
}

void sd_tono(uintptr_t base, const int16_t *tabla, int n, void (*espera)(void)) {
    // Recorremos la tabla de un periodo llamando a espera() entre muestras
    while (n-- > 0) {
        sd_pon(base, *tabla++);
        
        // Llamar a espera() para esperar un poco antes de grabar la siguiente muestra
        espera();
    }
}
