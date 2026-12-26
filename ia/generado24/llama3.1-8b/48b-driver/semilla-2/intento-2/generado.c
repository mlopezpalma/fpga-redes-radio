#include "hdl/48b-lora/ip/sw/lora_rx.h"

int lora_inicia(uintptr_t base, uint32_t sf) {
    if (lora_rx_comprueba(base)) return -1;
    if (sf != lora_rx_sf_valor(base)) return -1;
    return 0;
}

int lora_desempaqueta(const uint64_t *palabras, int n, uint32_t sf, uint16_t *simbolos, uint64_t *picos, uint64_t umbral) {
    int cuenta = 0;
    for (int i = 0; i < n; i++) {
        uint8_t simbolo = LORA_RX_CAMPO(palabras[i], LORA_RX_SF_VALOR_MSK);
        uint32_t pico = (palabras[i] >> LORA_RX_SF_VALOR_POS) & ((1 << 20) - 1); // solo considero los primeros 20 bits
        if (pico < umbral) cuenta++;
        simbolos[i] = simbolo;
        picos[i] = pico;
    }
    return cuenta;
}
