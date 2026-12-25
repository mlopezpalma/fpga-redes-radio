#include <stdint.h>

#define CIC_ID 0x29A00100u
#define CIC_FORMA_OFS 0x04u
#define CIC_ESTADO_OFS 0x08u

int cic_comprueba(uintptr_t base) {
    return (CIC_REG(base, CIC_ID_RESET) == CIC_ID);
}

uint32_t cic_forma_r(uintptr_t base) {
    return CIC_CAMPO(CIC_REG(base, CIC_FORMA_OFS), CIC_FORMA_R_MSK);
}

uint32_t cic_forma_n(uintptr_t base) {
    return CIC_CAMPO(CIC_REG(base, CIC_FORMA_OFS), CIC_FORMA_N_MSK);
}

uint32_t cic_forma_m(uintptr_t base) {
    return CIC_CAMPO(CIC_REG(base, CIC_FORMA_OFS), CIC_FORMA_M_MSK);
}

double cic_ganancia(uintptr_t base) {
    uint32_t r = cic_forma_r(base);
    uint32_t n = cic_forma_n(base);
    uint32_t m = cic_forma_m(base);

    double result = (r * m) * pow(10, -n); // Suponiendo que n es un exponente de 10
    return result;
}

uint32_t cic_pendientes(uintptr_t base) {
    return CIC_CAMPO(CIC_REG(base, CIC_ESTADO_OFS), CIC_ESTADO_OCUPACION_MSK);
}
