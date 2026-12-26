#include <stdint.h>
#include "demod_qpsk.h"

int demod_inicia(uintptr_t base, uint32_t l) {
    if (l != demod_qpsk_muestras_valor(base)) return -1;
    if (demod_qpsk_comprueba(base) == -1) return -1;
    return 0;
}

uint32_t demod_errores(const uint32_t *palabras, const uint8_t *tuser, const uint8_t *enviados, int n, int retardo) {
    uint32_t errores = 0;
    for (int i = retardo; i < n; i++) {
        uint32_t palabra = palabras[i];
        uint8_t tuser_symb = ((palabra >> DEMOD_QPSK_ESTADO_DESB_POS & DEMOD_QPSK_ESTADO_DESB_MSK) != 0) ? 1 : 0;
        if (tuser_symb != tuser[i % (n / 2)]) errores++;
    }
    return errores;
}
