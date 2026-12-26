#include "ordena.h"

int main() {
    uintptr_t base = (uintptr_t)/dev/mem;
    if (ordena_comprueba(base) == 0) {
        printf("No hay un ordena de esta versión en la base dada\n");
        return 1;
    }

    uint32_t forma_n = ordena_forma_n(base);
    uint32_t forma_w = ordena_forma_w(base);

    for (int i = 0; i < ORDENA_FORMA_N_MSK; i++) {
        printf("Byte %d: %08x\n", i, ORDENA_REG(base, ORDENA_FORMA_OFS + i));
    }

    uint64_t b[64];
    for (int i = 0; i < 64; i++) {
        b[i] = ORDENA_PON(ORDENA_ID_OFS, ORDENA_ID_RESET) |
               ORDENA_PON(ORDENA_FORMA_N_POS, forma_n) & ORDENA_FORMA_N_MSK |
               ORDENA_PON(ORDENA_FORMA_W_POS, forma_w) & ORDENA_FORMA_W_MSK;
    }

    // Para evitar el error de variable no utilizada
    for (int i = 0; i < 64; i++) {
        printf("b[%d] = %016llx\n", i, b[i]);
    }

    return 0;
}
