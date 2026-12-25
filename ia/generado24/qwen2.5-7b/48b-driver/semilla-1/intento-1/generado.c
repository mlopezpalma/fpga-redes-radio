#include "hdl/48b-lora/ip/sw/lora_rx.h"

int lora_inicia(uintptr_t base, uint32_t sf) {
    if (lora_rx_comprueba(base) != 0 || LORA_RX_CAMPO(lora_rx_sf_valor(base), LORA_RX_SF_VALOR_MSK) != sf) {
        return -1;
    }
    return 0;
}

int lora_desempaqueta(const uint64_t *palabras, int n, uint32_t sf, uint16_t *simbolos, uint64_t *picos, uint64_t umbral) {
    int cont = 0;

    for (int i = 0; i < n; ++i) {
        const uint64_t palabra = palabras[i];
        const uint32_t simbolo = (uint32_t)(palabra & ((1 << sf) - 1));
        const uint64_t pico = (palabra >> sf);

        if (pico < umbral) {
            *simbolos++ = simbolo;
            *picos++ = pico;
            ++cont;
        }
    }

    return cont;
}
