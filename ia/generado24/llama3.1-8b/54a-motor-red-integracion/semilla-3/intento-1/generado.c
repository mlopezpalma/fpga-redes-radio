#include <stdint.h>
#include "motor.h"

int motor_carga(uintptr_t base, const uint16_t *dir, const uint32_t *dato, int n) {
    if (motor_comprueba(base) != MOTOR_ID_RESET)
        return -1;
    for (int i = 0; i < n; i++) {
        motor_pon_cfg_dir_valor(base, dir[i]);
        motor_pon_cfg_dato_valor(base, dato[i]);
        motor_dispara_ctrl_we(base);
    }
    return n;
}

int motor_espera(uintptr_t base) {
    while (motor_estado_res(base)) {
        if (motor_estado_desb(base))
            return -1;
        motor_borra_estado_res(base);
    }
    return 0;
}
