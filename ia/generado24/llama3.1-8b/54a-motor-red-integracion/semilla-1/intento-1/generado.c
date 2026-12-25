#include <stdint.h>
#include <stdio.h>
#include "ip/sw/motor.h"

int motor_carga(uintptr_t base, const uint16_t *dir, const uint32_t *dato, int n) {
    if (motor_comprueba(base) != 0) return -1;

    for (int i = 0; i < n; i++) {
        MOTOR_REG(base, MOTOR_CFG_DIR_OFS) = dir[i];
        MOTOR_REG(base, MOTOR_CFG_DATO_OFS) = dato[i];
        motor_pon_ctrl_we(base);
        motor_dispara_ctrl_we(base);
    }

    return n;
}

int motor_espera(uintptr_t base) {
    while (1) {
        if (MOTOR_CAMPO(MOTOR_ESTADO_RES(base), MOTOR_ESTADO_DESB_POS)) break;
        motor_borra_estado_desb(base);
    }
    return 0;
}
