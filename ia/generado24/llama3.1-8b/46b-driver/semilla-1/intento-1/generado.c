#include "demod_qpsk.h"

int demod_inicia(uintptr_t base, uint32_t l) {
    if (l != demod_qpsk_muestras_valor(base)) {
        return -1;
    }
    int resultado = demod_qpsk_comprueba(base);
    if (resultado == 0) {
        return 0;
    } else {
        return -1;
    }
}

uint32_t demod_errores(const uint32_t *palabras, const uint8_t *tuser, 
                       const uint8_t *enviados, int n, int retardo) {
    if (retardo < 0 || retardo >= n) {
        return 0;
    }
    uint32_t errores = 0;
    for (int i = retardo; i < n; i++) {
        uint8_t tuser_simbolo = tuser[i % DEMOD_QPSK_MUESTRAS_VALOR_MSK];
        uint8_t enviado_simbolo = enviados[(i - retardo) % DEMOD_QPSK_MUESTRAS_VALOR_MSK];
        if (tuser_simbolo != enviado_simbolo) {
            errores++;
        }
    }
    return errores;
}
