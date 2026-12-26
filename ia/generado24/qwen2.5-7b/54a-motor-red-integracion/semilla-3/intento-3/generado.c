#include <stdint.h>
#include <stdio.h>

#define MOTOR_TAMANO 0x20u
#define MOTOR_ID 0x54A00100u

#define MOTOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MOTOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MOTOR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

int motor_comprueba(uintptr_t base) {
    return MOTOR_REG(base, MOTOR_ID_OFS) == MOTOR_ID_RESET;
}

uint32_t motor_cfg_dir_valor(uintptr_t base) {
    return MOTOR_CAMPO(MOTOR_REG(base, MOTOR_CFG_DIR_OFS), MOTOR_CFG_DIR_VALOR_MSK);
}

void motor_pon_cfg_dir_valor(uintptr_t base, uint32_t v) {
    MOTOR_REG(base, MOTOR_CFG_DIR_OFS) = MOTOR_PON(MOTOR_CFG_DIR_VALOR_MSK, v);
}

uint32_t motor_cfg_dato_valor(uintptr_t base) {
    return MOTOR_CAMPO(MOTOR_REG(base, MOTOR_CFG_DATO_OFS), MOTOR_CFG_DATO_MSK);
}

void motor_pon_cfg_dato_valor(uintptr_t base, uint32_t v) {
    MOTOR_REG(base, MOTOR_CFG_DATO_OFS) = MOTOR_PON(MOTOR_CFG_DATO_MSK, v);
}

void motor_dispara_ctrl_we(uintptr_t base) {
    uint32_t ctrl = MOTOR_REG(base, MOTOR_CTRL_OFS);
    MOTOR_REG(base, MOTOR_CTRL_OFS) = (ctrl & ~MOTOR_CTRL_WE_MSK) | 1;
}

uint32_t motor_ctrl_irq_en(uintptr_t base) {
    return MOTOR_REG(base, MOTOR_CTRL_OFS) & MOTOR_CTRL_IRQ_EN_MSK;
}

void motor_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    uint32_t ctrl = MOTOR_REG(base, MOTOR_CTRL_OFS);
    MOTOR_REG(base, MOTOR_CTRL_OFS) = (ctrl & ~MOTOR_CTRL_IRQ_EN_MSK) | (v << MOTOR_CTRL_IRQ_EN_POS);
}

uint32_t motor_estado_res(uintptr_t base) {
    return MOTOR_REG(base, MOTOR_ESTADO_OFS) & MOTOR_ESTADO_RES_MSK;
}

void motor_borra_estado_res(uintptr_t base) {
    uint32_t estado = MOTOR_REG(base, MOTOR_ESTADO_OFS);
    MOTOR_REG(base, MOTOR_ESTADO_OFS) = (estado | MOTOR_ESTADO_RES_MSK);
}

uint32_t motor_estado_desb(uintptr_t base) {
    return MOTOR_REG(base, MOTOR_ESTADO_OFS) & MOTOR_ESTADO_DESB_MSK;
}

void motor_borra_estado_desb(uintptr_t base) {
    uint32_t estado = MOTOR_REG(base, MOTOR_ESTADO_OFS);
    MOTOR_REG(base, MOTOR_ESTADO_OFS) = (estado | MOTOR_ESTADO_DESB_MSK);
}

uint32_t motor_estado_listo(uintptr_t base) {
    return MOTOR_REG(base, MOTOR_ESTADO_OFS) & MOTOR_ESTADO_LISTO_MSK;
}

int motor_carga(uintptr_t base, const uint16_t *dir, const uint32_t *dato, int n) {
    if (!motor_comprueba(base)) return -1;

    for (int i = 0; i < n; ++i) {
        motor_pon_cfg_dir_valor(base, MOTOR_CAMPO(dato[i], MOTOR_CFG_DIR_VALOR_MSK));
        motor_pon_cfg_dato_valor(base, MOTOR_CAMPO(dato[i], MOTOR_CFG_DATO_MSK));
        motor_dispara_ctrl_we(base);
    }
    return n;
}

int motor_espera(uintptr_t base) {
    while (motor_estado_listo(base) == 0 && motor_estado_desb(base) == 0) {}
    if (motor_estado_desb(base)) return -1;
    motor_borra_estado_res(base);
    return 0;
}
