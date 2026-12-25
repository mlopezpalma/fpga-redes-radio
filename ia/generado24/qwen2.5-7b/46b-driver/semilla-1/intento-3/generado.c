#include "demod_qpsk.h"

int demod_inicia(uintptr_t base, uint32_t l) {
    // Comprueba si el periférico es de la versión correcta
    if (demod_qpsk_comprueba(base) == -1)
        return -1;

    // Comprueba si MUESTRAS coincide con l
    uint32_t muestras = demod_qpsk_muestras_valor(base);
    const int posiciones = DEMOD_QPSK_MUESTRAS_VALOR_POS;
    if ((muestras >> posiciones) != l)
        return -1;

    return 0;
}

uint32_t demod_errores(const uint32_t *palabras, const uint8_t *tuser, const uint8_t *enviados, int n, int retardo) {
    uint32_t errores = 0;
    for (int i = 0; i < n; ++i) {
        // Decidir el símbolo del usuario
        uint8_t simbolo_usuario = tuser[i];
        if ((simbolo_usuario >> 6) == 0x4)
            simbolo_usuario -= 0x10;
        else if ((simbolo_usuario >> 6) == 0x5)
            simbolo_usuario += 0x10;

        // Saltar el retraso
        while (retardo > 0 && i < n - retardo)
            ++i, --retardo;

        // Comparar con el símbolo enviado
        uint8_t simbolo_enviado = enviados[i];
        if ((simbolo_usuario & 0x3) != (simbolo_enviado & 0x3))
            ++errores;
    }
    return errores;
}
