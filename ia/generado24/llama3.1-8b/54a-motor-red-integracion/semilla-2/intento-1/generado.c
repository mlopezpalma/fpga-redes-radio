#include <stdint.h>
#include <stdio.h>
#include <uio.h>

#define MOTOR_TAMANO 0x20u
#define MOTOR_ID 0x54A00100u

#define motor_comprueba(base) \
    (MOTOR_ID == * (volatile uint32_t *)((uintptr_t)(base) + MOTOR_ID_OFS))

void motor_pon_cfg_dir_valor(uintptr_t base, uint32_t v) {
    MOTOR_REG(base, MOTOR_CFG_DIR_OFS) = (v << MOTOR_CFG_DIR_VALOR_POS) & MOTOR_CFG_DIR_VALOR_MSK;
}

uint32_t motor_cfg_dato_valor(uintptr_t base) {
    return MOTOR_CAMPO(MOTOR_REG(base, MOTOR_CFG_DATO_OFS), CFG_DATO);
}

void motor_pon_ctrl_we(uintptr_t base) {
    MOTOR_PON(CTRL.WE_POS, 1);
}

int motor_carga(uintptr_t base, const uint16_t *dir, const uint32_t *dato, int n) {
    if (!motor_comprueba(base)) {
        return -1;
    }
    for (int i = 0; i < n; ++i) {
        motor_pon_cfg_dir_valor(base, dir[i]);
        motor_pon_cfg_dato_valor(base, dato[i]);
        motor_pon_ctrl_we(base);
    }
    return n;
}

void motor_borra_estado_desb(uintptr_t base) {
    MOTOR_REG(base, MOTOR_ESTADO_OFS) &= ~MOTOR_ESTADO_DESB_MSK;
}

int motor_espera(uintptr_t base) {
    if (motor_estado_desb(base)) {
        motor_borra_estado_desb(base);
        return -1;
    }
    while (motor_estado_res(base) != RES) {}
    motor_borra_estado_desb(base);
    return 0;
}
