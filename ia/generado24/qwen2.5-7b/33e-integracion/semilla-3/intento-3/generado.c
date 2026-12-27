#include "convolucion.h"

int convolucion_comprueba(uintptr_t base) {
    return CONVOLUCION_REG(base, CONVOLUCION_ID_OFS) == CONVOLUCION_ID_RESET;
}

uint32_t convolucion_ancho_valor(uintptr_t base) {
    return CONVOLUCION_REG(base, CONVOLUCION_ANCHO_OFS);
}

void convolucion_pon_fila0_k0(uintptr_t base, uint32_t v) {
    uint32_t val = CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS);
    val &= ~CONVOLUCION_FILA0_K0_MSK;
    val |= (v & 0xFF) << CONVOLUCION_FILA0_K0_POS;
    CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS) = val;
}

uint32_t convolucion_fila0_k1(uintptr_t base) {
    return CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS) >> 8 & 0xFF;
}

void convolucion_pon_fila0_k1(uintptr_t base, uint32_t v) {
    uint32_t val = CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS);
    val &= ~(CONVOLUCION_FILA0_K1_MSK >> 8);
    val |= ((v & 0xFF) << 8) & (CONVOLUCION_FILA0_K1_MSK >> 8);
    CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS) = val;
}

uint32_t convolucion_fila0_k2(uintptr_t base) {
    return CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS) >> 16 & 0xFF;
}

void convolucion_pon_fila0_k2(uintptr_t base, uint32_t v) {
    uint32_t val = CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS);
    val &= ~(CONVOLUCION_FILA0_K2_MSK >> 16);
    val |= ((v & 0xFF) << 16) & (CONVOLUCION_FILA0_K2_MSK >> 16);
    CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS) = val;
}

uint32_t convolucion_fila1_k3(uintptr_t base) {
    return CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS) & 0xFF;
}

void convolucion_pon_fila1_k3(uintptr_t base, uint32_t v) {
    uint32_t val = CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS);
    val &= ~CONVOLUCION_FILA1_K3_MSK;
    val |= (v & 0xFF) << CONVOLUCION_FILA1_K3_POS;
    CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS) = val;
}

uint32_t convolucion_fila1_k4(uintptr_t base) {
    return CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS) >> 8 & 0xFF;
}

void convolucion_pon_fila1_k4(uintptr_t base, uint32_t v) {
    uint32_t val = CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS);
    val &= ~(CONVOLUCION_FILA1_K4_MSK >> 8);
    val |= ((v & 0xFF) << 8) & (CONVOLUCION_FILA1_K4_MSK >> 8);
    CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS) = val;
}

uint32_t convolucion_fila1_k5(uintptr_t base) {
    return CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS) >> 16 & 0xFF;
}

void convolucion_pon_fila1_k5(uintptr_t base, uint32_t v) {
    uint32_t val = CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS);
    val &= ~(CONVOLUCION_FILA1_K5_MSK >> 16);
    val |= ((v & 0xFF) << 16) & (CONVOLUCION_FILA1_K5_MSK >> 16);
    CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS) = val;
}

uint32_t convolucion_fila2_k6(uintptr_t base) {
    return CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS) & 0xFF;
}

void convolucion_pon_fila2_k6(uintptr_t base, uint32_t v) {
    uint32_t val = CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS);
    val &= ~CONVOLUCION_FILA2_K6_MSK;
    val |= (v & 0xFF) << CONVOLUCION_FILA2_K6_POS;
    CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS) = val;
}

uint32_t convolucion_fila2_k7(uintptr_t base) {
    return CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS) >> 8 & 0xFF;
}

void convolucion_pon_fila2_k7(uintptr_t base, uint32_t v) {
    uint32_t val = CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS);
    val &= ~(CONVOLUCION_FILA2_K7_MSK >> 8);
    val |= ((v & 0xFF) << 8) & (CONVOLUCION_FILA2_K7_MSK >> 8);
    CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS) = val;
}

uint32_t convolucion_fila2_k8(uintptr_t base) {
    return CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS) >> 16 & 0xFF;
}

void convolucion_pon_fila2_k8(uintptr_t base, uint32_t v) {
    uint32_t val = CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS);
    val &= ~(CONVOLUCION_FILA2_K8_MSK >> 16);
    val |= ((v & 0xFF) << 16) & (CONVOLUCION_FILA2_K8_MSK >> 16);
    CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS) = val;
}

uint32_t convolucion_escala_desp(uintptr_t base) {
    return CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS) & 0xF;
}

void convolucion_pon_escala_desp(uintptr_t base, uint32_t v) {
    uint32_t val = CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS);
    val &= ~CONVOLUCION_ESCALA_DESP_MSK;
    val |= (v & 0xF) << CONVOLUCION_ESCALA_DESP_POS;
    CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS) = val;
}

uint32_t convolucion_escala_sesgo(uintptr_t base) {
    return CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS) >> 8 & 0xFF;
}

void convolucion_pon_escala_sesgo(uintptr_t base, uint32_t v) {
    uint32_t val = CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS);
    val &= ~(CONVOLUCION_ESCALA_SESGO_MSK >> 8);
    val |= ((v & 0xFF) << 8) & (CONVOLUCION_ESCALA_SESGO_MSK >> 8);
    CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS) = val;
}

uint32_t convolucion_estado_ocupacion(uintptr_t base) {
    return CONVOLUCION_REG(base, CONVOLUCION_ESTADO_OFS) & 0x1F;
}

void convolucion_carga(uintptr_t base, const int8_t k[9], unsigned desp, unsigned sesgo) {
    if (!convolucion_comprueba(base)) {
        return;
    }

    convolucion_pon_fila0_k0(base, (uint32_t)k[0]);
    convolucion_pon_fila0_k1(base, (uint32_t)k[1]);
    convolucion_pon_fila0_k2(base, (uint32_t)k[2]);
    convolucion_pon_fila1_k3(base, (uint32_t)k[3]);
    convolucion_pon_fila1_k4(base, (uint32_t)k[4]);
    convolucion_pon_fila1_k5(base, (uint32_t)k[5]);
    convolucion_pon_fila2_k6(base, (uint32_t)k[6]);
    convolucion_pon_fila2_k7(base, (uint32_t)k[7]);
    convolucion_pon_fila2_k8(base, (uint32_t)k[8]);
    CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS) = CONVOLUCION_PON(CONVOLUCION_ESCALA_DESP_POS, desp);
    CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS) |= (CONVOLUCION_PON(CONVOLUCION_ESCALA_SESGO_POS, sesgo)) >> 8;
}
