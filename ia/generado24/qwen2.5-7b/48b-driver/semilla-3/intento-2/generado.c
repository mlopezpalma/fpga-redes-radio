#include <stdint.h>
#include "hdl/48b-lora/ip/sw/lora_rx.h"

int lora_inicia(uintptr_t base, uint32_t sf) {
    if (lora_rx_comprueba(base) != 0 || LORA_RX_CAMPO(LORA_RX_SF_VALOR_POS + LORA_RX_SF_VALOR_MSK, LORA_RX_SF_VALOR_MSK) != (sf << LORA_RX_SF_VALOR_POS & LORA_RX_SF_VALOR_MSK)) {
        return -1;
    }
    return 0;
}

int lora_desempaqueta(const uint64_t *palabras, int n, uint32_t sf, uint16_t *simbolos, uint64_t *picos, uint64_t umbral) {
    int count = 0;

    for (int i = 0; i < n; ++i) {
        uint32_t symbol = LORA_RX_CAMPO(palabras[i], LORA_RX_SF_VALOR_MSK) >> LORA_RX_SF_VALOR_POS;
        if (symbol >= sf) continue;

        uint64_t picos_val = palabras[i] >> 8 * sf;
        if (picos_val < umbral) {
            simbolos[count] = symbol;
            picos[count++] = picos_val;
        }
    }

    return count;
}
