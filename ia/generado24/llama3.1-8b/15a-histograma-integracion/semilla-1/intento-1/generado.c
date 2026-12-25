#include "histograma.h"
#include <stdint.h>
#include <stdbool.h>

int hist_borra(uintptr_t base) {
    // Pone EN a 0 y a 1 y espera a que ESTADO.LISTO valga 1, con un límite de iteraciones.
    uint32_t ctrl = HISTOGRAMA_REG(base, HISTOGRAMA_CTRL_OFS);
    for (int i = 0; i < 1000000; i++) {
        if ((ctrl & HISTOGRAMA_PON(HISTOGRAMA_CTRL_EN_POS, 1)) == 0) {
            // EN a 0
            histograma_pon_ctrl_en(base, 0);
        } else if (histograma_estado_listo(base)) {
            // ESTADO.LISTO valga 1
            break;
        }
    }
    return 0;
}

int hist_lee(uintptr_t base, uint32_t *cuentas, int n) {
    // Comprueba el ID y que n no pase de CASILLAS.
    if (histograma_comprueba(base) != HISTOGRAMA_ID) {
        return -1;
    }
    if (n > 1024 / 2) { // CASILLAS = 1024
        return -1;
    }

    int leidas = 0;
    for (int i = 0; i < n; i++) {
        uint32_t dir = histograma_dir_valor(base);
        *cuentas++ = histograma_cuenta_valor(base);
        leidas++;
        // Escribir DIR y leer CUENTA
        histograma_pon_dir_valor(base, dir);
    }
    return leidas;
}
