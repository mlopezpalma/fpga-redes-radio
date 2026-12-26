#include <stdint.h>

int lora_inicia(uintptr_t base, uint32_t sf) {
    if (lora_rx_comprueba(base) != 0 || (sf & ~0x7u)) {
        return -1;
    }
    LORA_RX_PON(LORA_RX_SF_OFS, sf);
    return 0;
}

int lora_desempaqueta(const uint64_t *palabras, int n, uint32_t sf, uint16_t *simbolos, uint64_t *picos, uint64_t umbral) {
    int count = 0;

    for (int i = 0; i < n; ++i) {
        uint32_t palabra = LORA_RX_REG(base, 0x0C + i * 8);
        if ((palabra >> 33u) > umbral) continue;
        simbolos[i] = (uint16_t)(palabra & ((1 << sf) - 1));
        picos[i] = (uint64_t)(palabra >> sf);
        count++;
    }

    return count;
}
