#include <stdint.h>

int clasificador_comprueba(uintptr_t base) {
    return CLASIFICADOR_REG(base, CLASIFICADOR_ID_OFS) == CLASIFICADOR_ID_RESET;
}

uint32_t clasificador_ctrl_irq_en(uintptr_t base) {
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_CTRL_OFS), CLASIFICADOR_CTRL_IRQ_EN_MSK);
}

void clasificador_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    clasificador_reg_write(base, CLASIFICADOR_CTRL_OFS, CLASIFICADOR_PON(CLASIFICADOR_CTRL_IRQ_EN_MSK, v));
}

uint32_t clasificador_estado_trama(uintptr_t base) {
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_ESTADO_OFS), CLASIFICADOR_ESTADO_TRAMA_MSK);
}

void clasificador_borra_estado_trama(uintptr_t base) {
    clasificador_reg_write(base, CLASIFICADOR_ESTADO_OFS, CLASIFICADOR_PON(CLASIFICADOR_ESTADO_TRAMA_MSK, 1));
}

uint32_t clasificador_estado_desb(uintptr_t base) {
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_ESTADO_OFS), CLASIFICADOR_ESTADO_DESB_MSK);
}

void clasificador_borra_estado_desb(uintptr_t base) {
    clasificador_reg_write(base, CLASIFICADOR_ESTADO_OFS, CLASIFICADOR_PON(CLASIFICADOR_ESTADO_DESB_MSK, 1));
}

uint32_t clasificador_clase_valor(uintptr_t base) {
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_CLASE_OFS), CLASIFICADOR_CLASE_VALOR_MSK);
}

uint32_t clasificador_punt_valor(uintptr_t base) {
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_PUNT_OFS), CLASIFICADOR_PUNT_VALOR_MSK);
}

uint32_t clasificador_rasgos_f0(uintptr_t base) {
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_RASGOS_OFS), CLASIFICADOR_RASGOS_F0_MSK);
}

uint32_t clasificador_rasgos_f1(uintptr_t base) {
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_RASGOS_OFS), CLASIFICADOR_RASGOS_F1_MSK);
}

uint32_t clasificador_rasgos_f2(uintptr_t base) {
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_RASGOS_OFS), CLASIFICADOR_RASGOS_F2_MSK);
}

uint32_t clasificador_rasgo3_valor(uintptr_t base) {
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_RASGO3_OFS), CLASIFICADOR_RASGO3_VALOR_MSK);
}

uint32_t clasificador_muestras_valor(uintptr_t base) {
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_MUESTRAS_OFS), CLASIFICADOR_MUESTRAS_VALOR_MSK);
}

void clasificador_reg_write(uintptr_t base, uint32_t ofs, uint32_t v) {
    CLASIFICADOR_REG(base, ofs) = v;
}
