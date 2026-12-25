#include <stdint.h>

#define PWM_TAMANO 0x40u
#define PWM_ID 0x21A00100u

#define PWM_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define PWM_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define PWM_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

int pwm_arranca(uintptr_t base, uint32_t f_clk, uint32_t f_pwm) {
    if (pwm_comprueba(base) != -1) {
        // Calcular PRESC para PERIODO de 16 bits
        uint32_t presc = (f_clk / (4 * f_pwm)) & 0xFF;
        PWM_REG(base, PWM_CTRL_OFS) |= PWM_PON(PWM_CTRL_PRESC_POS, presc);

        // Establecer PERIODO a 65535 (máximo valor en 16 bits)
        PWM_REG(base, PWM_PERIODO_OFS) = 0xFFFF;

        // Borrar FIN
        PWM_REG(base, PWM_ESTADO_OFS) |= PWM_PON(PWM_ESTADO_FIN_POS, 1);

        // Arrancar PWM
        uint32_t ctrl = PWM_REG(base, PWM_CTRL_OFS);
        if ((ctrl & PWM_CTRL_EN_MSK) == 0) {
            PWM_REG(base, PWM_CTRL_OFS) |= PWM_PON(PWM_CTRL_EN_POS, 1);
        }

        // Establecer CMP a 0 para todos los canales
        pwm_pon_cmp0_valor(base, 0);
        pwm_pon_cmp1_valor(base, 0);
        pwm_pon_cmp2_valor(base, 0);
        pwm_pon_cmp3_valor(base, 0);

        return 0;
    }
    return -1;
}

void pwm_ciclo(uintptr_t base, int canal, uint32_t milesimas) {
    if (canal >= 0 && canal <= 3) {
        uint32_t periodo = PWM_REG(base, PWM_PERIODO_OFS);
        uint32_t ciclo = (periodo * milesimas / 1000) & 0xFFFF;
        switch (canal) {
            case 0:
                pwm_pon_cmp0_valor(base, ciclo);
                break;
            case 1:
                pwm_pon_cmp1_valor(base, ciclo);
                break;
            case 2:
                pwm_pon_cmp2_valor(base, ciclo);
                break;
            case 3:
                pwm_pon_cmp3_valor(base, ciclo);
                break;
        }
    }
}

int pwm_fin(uintptr_t base) {
    uint32_t fin = PWM_REG(base, PWM_ESTADO_OFS) & PWM_CAMPO(PWM_REG(base, PWM_ESTADO_OFS), PWM_ESTADO_FIN_MSK);
    if (fin != 0) {
        PWM_REG(base, PWM_ESTADO_OFS) |= PWM_PON(PWM_ESTADO_FIN_POS, 1);
    }
    return fin;
}
