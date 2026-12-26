#include "histograma.h"

void hist_borra(uintptr_t base) {
    // Pone EN a 0 y espera a que ESTADO.LISTO valga 1, con un límite de iteraciones.
    uint32_t ctrl_en = histograma_ctrl_en(base);
    uint32_t estado_listo = histograma_estado_listo(base);

    int i = 0;
    while (estado_listo == 0 && i < 100000) {
        // Esperar a que ESTADO.LISTO valga 1
        ctrl_en = histograma_ctrl_en(base);
        estado_listo = histograma_estado_listo(base);
        i++;
    }

    if (i >= 100000) {
        // Error: no se ha llegado al estado LISTO en el plazo máximo.
        return;
    }

    // Poner EN a 0
    histograma_pon_ctrl_en(base, 0);

    // Esperar a que ESTADO.LISTO valga 1
    i = 0;
    while (estado_listo == 0 && i < 100000) {
        estado_listo = histograma_estado_listo(base);
        ctrl_en = histograma_ctrl_en(base); 
        if (ctrl_en == 0) break; // Si EN es 0, ya no hay nada más que hacer
        i++;
    }

    if (i >= 100000) {
        // Error: no se ha llegado al estado LISTO en el plazo máximo.
        return;
    }
}

int hist_lee(uintptr_t base, uint32_t *cuentas, int n) {
    // Comprueba el ID y que n no pase de CASILLAS
    if (histograma_comprueba(base) != 0 || n > HISTOGRAMA_CASILLAS_VALOR_MSK) {
        return -1;
    }

    int leidas = 0;

    for (int i = 0; i < n; i++) {
        // Para cada casilla escribe DIR y lee CUENTA
        uint32_t dir = histograma_dir_valor(base);
        uint32_t cuenta = histograma_cuenta_valor(base);

        // Guardar la cuenta en el array de cuentas
        cuentas[i] = cuenta;

        leidas++;
    }

    return leidas;
}
