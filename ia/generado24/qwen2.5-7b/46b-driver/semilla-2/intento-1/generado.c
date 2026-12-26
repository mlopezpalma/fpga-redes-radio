#include <stdint.h>
#include "demod_qpsk.h"

int demod_inicia(uintptr_t base, uint32_t l) {
    if (l != 4) return -1; // Solo admite MUESTRAS = 4
    if (demod_qpsk_comprueba(base) == -1) return -1;
    return 0;
}

uint32_t demod_errores(const uint32_t *palabras, const uint8_t *tuser, const uint8_t *enviados, int n, int retardo) {
    uint32_t errores = 0;
    for (int i = 0; i < n; ++i) {
        if (i >= retardo && i - retardo < DEMOD_QPSK_MUESTRAS_valor(base)) { // Saltar primeros retardo símbolos
            uint8_t decidido = (tuser[i] >> 6) & 0x3; // Decidir del tuser[2:1]
            if (decidido != *enviados++) ++errores;
        }
    }
    return errores;
}
