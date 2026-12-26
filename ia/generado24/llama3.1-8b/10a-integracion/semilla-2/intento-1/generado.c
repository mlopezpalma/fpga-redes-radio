#include "ordena.h"

int main() {
    uintptr_t base = (uintptr_t)/dev/mem;
    if (ordena_comprueba(base) == 0) {
        printf("No hay un ordena de esta versión en la base dada\n");
        return 1;
    }

    uint32_t forma_n = ordena_forma_n(base);
    uint32_t forma_w = ordena_forma_w(base);

    for (int i = 0; i < N * W / 8; i++) {
        printf("Byte %d: %08x\n", i, ORDENA_REG(base, ORDENA_FORMA_OFS + i));
    }

    uint64_t b[64];
    for (int i = 0; i < 64; i++) {
        b[i] = ORDENA_PON(ORDENA_ID_OFS, ORDENA_ID_RESET) |
               ORDENA_PON(ORDENA_FORMA_OFS, ORDENA_PON(ORDENA_FORMA_N_POS, forma_n)) |
               ORDENA_PON(ORDENA_FORMA_W_POS, forma_w);
    }

    return 0;
}
