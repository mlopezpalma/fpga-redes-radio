#include "cic.h"
#include <math.h>

#define CIC_FORMA(base) (CIC_REG(base, CIC_FORMA_OFS))
#define CIC_ESTADO(base) (CIC_REG(base, CIC_ESTADO_OFS))

int cic_comprueba(uintptr_t base) {
    return CIC_ID_RESET == CIC_REG(base, CIC_ID_OFS);
}

uint32_t cic_forma_r(uintptr_t base) {
    uint32_t forma = CIC_FORMA(base);
    return (forma & CIC_FORMA_R_MSK) >> CIC_FORMA_R_POS;
}

uint32_t cic_forma_n(uintptr_t base) {
    uint32_t forma = CIC_FORMA(base);
    return (forma & CIC_FORMA_N_MSK) >> CIC_FORMA_N_POS;
}

uint32_t cic_forma_m(uintptr_t base) {
    uint32_t forma = CIC_FORMA(base);
    return (forma & CIC_FORMA_M_MSK) >> CIC_FORMA_M_POS;
}

uint32_t cic_estado_ocupacion(uintptr_t base) {
    uint32_t estado = CIC_ESTADO(base);
    return (estado & CIC_ESTADO_OCUPACION_MSK) >> CIC_ESTADO_OCUPACION_POS;
}

double cic_ganancia(uintptr_t base) {
    uint32_t r = cic_forma_r(base);
    uint32_t n = cic_forma_n(base);
    uint32_t m = cic_forma_m(base);

    return (r * m) * pow(1.0, n);
}
