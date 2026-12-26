#include "cic.h"

int cic_comprueba(uintptr_t base) {
    return CIC_ID_RESET == CIC_REG(base, CIC_ID_OFS);
}

uint32_t cic_forma_r(uintptr_t base) {
    return (CIC_CAMPO(CIC_REG(base, CIC_FORMA_OFS), CIC_FORMA_R_MSK));
}

uint32_t cic_forma_n(uintptr_t base) {
    return (CIC_CAMPO(CIC_REG(base, CIC_FORMA_OFS), CIC_FORMA_N_MSK));
}

uint32_t cic_forma_m(uintptr_t base) {
    return (CIC_CAMPO(CIC_REG(base, CIC_FORMA_OFS), CIC_FORMA_M_MSK));
}

uint32_t cic_estado_ocupacion(uintptr_t base) {
    return (CIC_CAMPO(CIC_REG(base, CIC_ESTADO_OFS), CIC_ESTADO_OCUPACION_MSK));
}
