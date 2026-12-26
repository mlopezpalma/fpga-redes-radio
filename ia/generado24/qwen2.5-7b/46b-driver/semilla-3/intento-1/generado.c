#include <stdint.h>
#include "hdl/46b-demod-qpsk/ip/sw/demod_qpsk.h"

int demod_inicia(uintptr_t base, uint32_t l) {
    if (demod_qpsk_comprueba(base) != DEMOD_QPSK_ID_RESET || l != 0x00000004u) {
        return -1;
    }
    return 0;
}

uint32_t demod_errores(const uint32_t *palabras, const uint8_t *tuser, const uint8_t *enviados, int n, int retardo) {
    uint32_t errores = 0;
    for (int i = 0; i < n; ++i) {
        if (i >= retardo && i + retardo < n) {
            uint8_t decidido = tuser[i];
            uint8_t enviado = enviados[i - retardo];
            for (int j = 0; j < 2; ++j) {
                if ((decidido & 0x3u) != (enviado & 0x3u)) {
                    errores++;
                }
                decidido >>= 2;
                enviado >>= 2;
            }
        }
    }
    return errores;
}
