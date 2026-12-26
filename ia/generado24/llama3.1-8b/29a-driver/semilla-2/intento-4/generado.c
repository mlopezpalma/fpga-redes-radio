#include "sw/cic.h"
#include <math.h>

int cic_inicia(uintptr_t base) {
    uint32_t id = CIC_REG(base, CIC_ID_OFS);
    if (id != CIC_ID_RESET) {
        return -1; // ID no coincide con el esperado
    }
    return 0;
}

double cic_ganancia(uintptr_t base) {
    uint32_t forma = CIC_REG(base, CIC_FORMA_OFS);
    uint32_t r = cic_forma_r(base), n = cic_forma_n(base), m = cic_forma_m(base);
    return (double)r * m / pow(2.0, n);
}

uint32_t cic_pendientes(uintptr_t base) {
    uint32_t estado = CIC_REG(base, CIC_ESTADO_OFS);
    return (estado & CIC_PON(CIC_ESTADO_OCUPACION_MSK, 1)) >> CIC_ESTADO_OCUPACION_POS;
}
