#include <stdint.h>
#include <stdio.h>

#define MOTOR_TAMANO 0x20u
#define MOTOR_ID 0x54A00100u

/* ID: Identificador: 54A, versión 1.0 */
#define MOTOR_ID_OFS 0x00u
#define MOTOR_ID_RESET 0x54A00100u

/* CFG_DIR: Dirección de configuración: bit 11 a 0, palabra de descriptor; a 1, sesgo */
#define MOTOR_CFG_DIR_OFS 0x04u
#define MOTOR_CFG_DIR_VALOR_POS 0u
#define MOTOR_CFG_DIR_VALOR_MSK 0x00000FFFu

/* CFG_DATO: Dato de configuración */
#define MOTOR_CFG_DATO_OFS 0x08u

/* CTRL: Control */
#define MOTOR_CTRL_OFS 0x0Cu
#define MOTOR_CTRL_WE_POS 0u
#define MOTOR_CTRL_WE_MSK 0x00000001u
#define MOTOR_CTRL_IRQ_EN_POS 1u
#define MOTOR_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define MOTOR_ESTADO_OFS 0x10u
#define MOTOR_ESTADO_RES_POS 0u
#define MOTOR_ESTADO_RES_MSK 0x00000001u
#define MOTOR_ESTADO_DESB_POS 1u
#define MOTOR_ESTADO_DESB_MSK 0x00000002u
#define MOTOR_ESTADO_LISTO_POS 2u
#define MOTOR_ESTADO_LISTO_MSK 0x00000004u

/* acceso: base es la dirección del periférico para el procesador */
#define MOTOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MOTOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MOTOR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un motor de esta versión; -1 si no */
int motor_comprueba(uintptr_t base);
uint32_t motor_cfg_dir_valor(uintptr_t base);
void motor_pon_cfg_dir_valor(uintptr_t base, uint32_t v);
uint32_t motor_cfg_dato_valor(uintptr_t base);
void motor_pon_cfg_dato_valor(uintptr_t base, uint32_t v);
void motor_dispara_ctrl_we(uintptr_t base);
uint32_t motor_ctrl_irq_en(uintptr_t base);
void motor_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t motor_estado_res(uintptr_t base) { return MOTOR_REG(base, MOTOR_ESTADO_OFS) & MOTOR_ESTADO_RES_MSK; }
void motor_borra_estado_res(uintptr_t base) { MOTOR_REG(base, MOTOR_ESTADO_OFS) = (MOTOR_REG(base, MOTOR_ESTADO_OFS) | MOTOR_ESTADO_DESB_MSK); }
uint32_t motor_estado_desb(uintptr_t base) { return MOTOR_REG(base, MOTOR_ESTADO_OFS) & MOTOR_ESTADO_DESB_MSK; }
void motor_borra_estado_desb(uintptr_t base) { MOTOR_REG(base, MOTOR_ESTADO_OFS) = (MOTOR_REG(base, MOTOR_ESTADO_OFS) | MOTOR_ESTADO_RES_MSK); }
uint32_t motor_estado_listo(uintptr_t base) { return MOTOR_REG(base, MOTOR_ESTADO_OFS) & MOTOR_ESTADO_LISTO_MSK; }

void motor_pon_ctrl_we(uintptr_t base) { MOTOR_REG(base, MOTOR_CTRL_OFS) = (MOTOR_REG(base, MOTOR_CTRL_OFS) | MOTOR_CTRL_WE_MSK); }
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
        if (MOTOR_CAMPO(motor_estado_res(base), MOTOR_ESTADO_DESB_POS)) break;
        motor_borra_estado_desb(base);
    }
    return 0;
}
