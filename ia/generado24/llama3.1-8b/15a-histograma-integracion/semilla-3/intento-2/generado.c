#include "histograma.h"

void hist_borra(uintptr_t base) {
    uint32_t ctrl = histograma_ctrl_en(base);
    while (ctrl == 0 && histograma_estado_listo(base) != 1) {
        ctrl = histograma_ctrl_en(base);
        if (ctrl > 10000000) { // Límite de iteraciones
            break;
        }
    }
}

int hist_lee(uintptr_t base, uint32_t *cuentas, int n) {
    if (histograma_comprueba(base) != 0 || n > HISTOGRAMA_CASILLAS_VALOR_MSK) {
        return -1; // Error de identificación o número de casillas
    }

    int leidas = 0;
    for (int i = 0; i < n && leidas < HISTOGRAMA_CASILLAS_VALOR_MSK; i++) {
        histograma_pon_dir_valor(base, HISTOGRAMA_DIR_VALOR_MSK | i);
        uint32_t cuenta = histograma_cuenta_valor(base);
        cuentas[i] = cuenta;
        leidas++;
    }
    return leidas;
}
