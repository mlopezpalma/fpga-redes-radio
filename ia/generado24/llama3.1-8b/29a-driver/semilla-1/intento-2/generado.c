#include "sw/cic.h"
#include <math.h>

int cic_inicia(uintptr_t base) {
    uint32_t id = CIC_REG(base, CIC_ID_OFS);
    if (id == CIC_ID_RESET) {
        return -1; // No se encuentra el ID correcto
    }
    return 0;
}

double cic_ganancia(uintptr_t base) {
    uint32_t forma = CIC_REG(base, CIC_FORMA_OFS);
    uint32_t r = CIC_CAMPO(forma, CIC_FORMA_R);
    uint32_t n = (forma >> CIC_FORMA_N_POS) & CIC_FORMA_N_MSK;
    uint32_t m = (forma >> CIC_FORMA_M_POS) & CIC_FORMA_M_MSK;

    double ganancia = pow(r * m, n);
    return ganancia;
}

uint32_t cic_pendientes(uintptr_t base) {
    uint32_t estado = CIC_REG(base, CIC_ESTADO_OFS);
    return (estado >> CIC_ESTADO_OCUPACION_POS) & CIC_ESTADO_OCUPACION_MSK;
}
