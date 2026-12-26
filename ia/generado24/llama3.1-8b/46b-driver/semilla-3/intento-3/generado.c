#include "demod_qpsk.h"

int demod_inicia(uintptr_t base, uint32_t l) {
    if (l != demod_qpsk_muestras_valor(base)) {
        return -1;
    }
    int resultado = demod_qpsk_comprueba(base);
    if (resultado == -1) {
        return -1;
    }
    return 0;
}

uint32_t demod_errores(const uint32_t *palabras, const uint8_t *tuser, 
                       const uint8_t *enviados, int n, int retardo) {
    uint32_t errores = 0;
    for (int i = retardo; i < n; i++) {
        uint32_t palabra = palabras[i];
        uint8_t tuser_symb = DEMOD_QPSK_CAMPO(palabra, DEMOD_QPSK_TUSER_MSK);
        uint8_t enviados_symb = enviados[(i - retardo) % (n / 2)];
        if ((tuser_symb ^ enviados_symb) & 0x03u) {
            errores++;
        }
    }
    return errores;
}
