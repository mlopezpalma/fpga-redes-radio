#include <stdint.h>

#define MOTOR_TAMANO 0x20u

#define MOTOR_ID 0x54A00100u

#define MOTOR_ID_OFS 0x00u
#define MOTOR_CFG_DIR_OFS 0x04u
#define MOTOR_CFG_DATO_OFS 0x08u
#define MOTOR_CTRL_OFS 0x0Cu
#define MOTOR_ESTADO_OFS 0x10u

#define MOTOR_CFG_DIR_VALOR_POS 0u
#define MOTOR_CFG_DIR_VALOR_MSK 0x00000FFFu

#define MOTOR_CTRL_WE_POS 0u
#define MOTOR_CTRL_WE_MSK 0x00000001u

#define MOTOR_ESTADO_RES_POS 0u
#define MOTOR_ESTADO_RES_MSK 0x00000001u

#define MOTOR_ESTADO_DESB_POS 1u
#define MOTOR_ESTADO_DESB_MSK 0x00000002u

#define MOTOR_ESTADO_LISTO_POS 2u
#define MOTOR_ESTADO_LISTO_MSK 0x00000004u

#define MOTOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MOTOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MOTOR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

int motor_comprueba(uintptr_t base) {
    return MOTOR_REG(base, MOTOR_ID_OFS) == MOTOR_ID;
}

uint32_t motor_cfg_dir_valor(uintptr_t base) {
    return MOTOR_REG(base, MOTOR_CFG_DIR_OFS);
}

void motor_pon_cfg_dir_valor(uintptr_t base, uint32_t v) {
    MOTOR_REG(base, MOTOR_CFG_DIR_OFS) = v;
}

uint32_t motor_cfg_dato_valor(uintptr_t base) {
    return MOTOR_REG(base, MOTOR_CFG_DATO_OFS);
}

void motor_pon_cfg_dato_valor(uintptr_t base, uint32_t v) {
    MOTOR_REG(base, MOTOR_CFG_DATO_OFS) = v;
}

void motor_dispara_ctrl_we(uintptr_t base) {
    uint32_t valor = MOTOR_REG(base, MOTOR_CTRL_OFS);
    MOTOR_REG(base, MOTOR_CTRL_OFS) = (valor | MOTOR_CTRL_WE_MSK);
}

int motor_espera(uintptr_t base) {
    uint32_t estado;
    do {
        estado = MOTOR_REG(base, MOTOR_ESTADO_OFS);
    } while ((estado & MOTOR_ESTADO_RES_MSK) == 0);
    if (estado & MOTOR_ESTADO_DESB_MSK)
        return -1;
    return 0;
}

int motor_carga(uintptr_t base, const uint16_t *dir, const uint32_t *dato, int n) {
    if (!motor_comprueba(base))
        return -1;

    for (int i = 0; i < n; ++i) {
        motor_pon_cfg_dir_valor(base, MOTOR_CAMPO(dato[i], MOTOR_CFG_DIR_VALOR_MSK));
        motor_dispara_ctrl_we(base);
    }
    return n;
}
