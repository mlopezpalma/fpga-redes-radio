#include "hdl/48b-lora/ip/sw/lora_rx.h"

int lora_inicia(uintptr_t base, uint32_t sf) {
    if (lora_rx_comprueba(base) == -1) return -1;
    if (sf != lora_rx_sf_valor(base)) return -1;
    return 0; // Inicialización exitosa
}

int lora_desempaqueta(const uint64_t *palabras, int n, uint32_t sf, uint16_t *simbolos, uint64_t *picos, uint64_t umbral) {
    int cuenta = 0;
    for (int i = 0; i < n; i++) {
        uint64_t palabra = palabras[i];
        uint32_t mask = LORA_RX_SF_VALOR_MSK;
        uint16_t simbolo = (palabra & mask) >> LORA_RX_SF_VALOR_POS;
        uint64_t pico = (palabra >> sf) & ((1ULL << 33) - 1);
        if (pico < umbral) cuenta++;
        simbolos[i] = simbolo;
        picos[i] = pico;
    }
    return cuenta;
}
