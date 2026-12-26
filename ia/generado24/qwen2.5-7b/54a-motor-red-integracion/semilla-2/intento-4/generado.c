#include <stdint.h>
#include <stdlib.h>

#define MOTOR_TAMANO 0x20u
#define MOTOR_ID 0x54A00100u

uint32_t motor_reg(uintptr_t base, uint32_t ofs) {
    return MOTOR_REG(base, ofs);
}

void motor_pon(uintptr_t base, uint32_t ofs, uint32_t v) {
    MOTOR_PON(ofs, v);
}

int motor_comprueba(uintptr_t base) {
    return (motor_reg(base, MOTOR_ID_OFS) & MOTOR_ID_RESET) == MOTOR_ID_RESET;
}

uint32_t motor_cfg_dir_valor(uintptr_t base) {
    return motor_reg(base, MOTOR_CFG_DIR_OFS);
}

void motor_pon_cfg_dir_valor(uintptr_t base, uint32_t v) {
    motor_pon(base, MOTOR_CFG_DIR_OFS, v);
}

uint32_t motor_cfg_dato_valor(uintptr_t base) {
    return *((volatile uint8_t *)((uintptr_t)(base) + (MOTOR_CFG_DATO_OFS)));
}

void motor_pon_cfg_dato_valor(uintptr_t base, uint32_t v) {
    *((volatile uint8_t *)((uintptr_t)(base) + (MOTOR_CFG_DATO_OFS))) = (uint8_t)v;
}

void motor_dispara_ctrl_we(uintptr_t base) {
    motor_pon(base, MOTOR_CTRL_OFS, 1);
}

uint32_t motor_ctrl_irq_en(uintptr_t base) {
    return motor_reg(base, MOTOR_CTRL_OFS) & MOTOR_CTRL_IRQ_EN_MSK;
}

void motor_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    motor_pon(base, MOTOR_CTRL_OFS, (v << MOTOR_CTRL_IRQ_EN_POS));
}

uint32_t motor_estado_res(uintptr_t base) {
    return motor_reg(base, MOTOR_ESTADO_OFS) & MOTOR_ESTADO_RES_MSK;
}

void motor_borra_estado_res(uintptr_t base) {
    if (motor_reg(base, MOTOR_ESTADO_OFS) & MOTOR_ESTADO_RES_MSK)
        motor_pon(base, MOTOR_ESTADO_OFS, 1);
}

uint32_t motor_estado_desb(uintptr_t base) {
    return motor_reg(base, MOTOR_ESTADO_OFS) & MOTOR_ESTADO_DESB_MSK;
}

void motor_borra_estado_desb(uintptr_t base) {
    if (motor_reg(base, MOTOR_ESTADO_OFS) & MOTOR_ESTADO_DESB_MSK)
        motor_pon(base, MOTOR_ESTADO_OFS, 1);
}

uint32_t motor_estado_listo(uintptr_t base) {
    return motor_reg(base, MOTOR_ESTADO_OFS) & MOTOR_ESTADO_LISTO_MSK;
}

int motor_carga(uintptr_t base, const uint16_t *dir, const uint32_t *dato, int n) {
    if (!motor_comprueba(base))
        return -1;

    for (int i = 0; i < n; i++) {
        motor_pon_cfg_dir_valor(base, dir[i]);
        motor_dispara_ctrl_we(base);
        motor_pon_cfg_dato_valor(base, dato[i]);
        motor_dispara_ctrl_we(base);
    }
    return n;
}

int motor_espera(uintptr_t base) {
    while (!motor_estado_listo(base))
        ;
    if (motor_reg(base, MOTOR_ESTADO_OFS) & MOTOR_ESTADO_DESB_MSK)
        return -1;
    motor_borra_estado_res(base);
    motor_borra_estado_desb(base);
    return 0;
}
