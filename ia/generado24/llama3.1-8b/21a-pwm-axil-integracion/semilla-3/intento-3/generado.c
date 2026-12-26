#include "pwm.h"

int pwm_arranca(uintptr_t base, uint32_t f_clk, uint32_t f_pwm) {
    // Comprobamos que el ID sea correcto
    if (PWM_REG(base, PWM_ID_OFS) != PWM_ID_RESET)
        return -1;

    // Calculamos el PRESC más pequeño para dejar PERIODO en 16 bits
    uint32_t presc = f_clk / f_pwm;
    while ((presc * 256 + 255) > (1 << 16)) {
        presc++;
    }

    // Ponemos los cuatro CMP a 0
    PWM_REG(base, PWM_CMP0_OFS) = PWM_PON(PWM_CUENTA_VALOR_POS, 0);
    PWM_REG(base, PWM_CMP1_OFS) = PWM_PON(PWM_CUENTA_VALOR_POS, 0);
    PWM_REG(base, PWM_CMP2_OFS) = PWM_PON(PWM_CUENTA_VALOR_POS, 0);
    PWM_REG(base, PWM_CMP3_OFS) = PWM_PON(PWM_CUENTA_VALOR_POS, 0);

    // Borramos FIN
    pwm_borra_estado_fin(base);

    // Establecemos el PRESC y arrancamos
    PWM_pon_ctrl_presc(base, presc);
    PWM_REG(base, PWM_CTRL_OFS) |= PWM_PON(PWM_CTRL_EN_POS, 1);

    return 0;
}

void pwm_ciclo(uintptr_t base, int canal, uint32_t milesimas) {
    // Redondeamos a la más cercana milésima
    if (milesimas > 1000)
        milesimas = 1000;

    // Ponemos el ciclo de trabajo del canal en milésimas
    switch (canal) {
        case 0:
            PWM_REG(base, PWM_CMP0_OFS) = PWM_PON(PWM_CUENTA_VALOR_POS, milesimas);
            break;
        case 1:
            PWM_REG(base, PWM_CMP1_OFS) = PWM_PON(PWM_CUENTA_VALOR_POS, milesimas);
            break;
        case 2:
            PWM_REG(base, PWM_CMP2_OFS) = PWM_PON(PWM_CUENTA_VALOR_POS, milesimas);
            break;
        case 3:
            PWM_REG(base, PWM_CMP3_OFS) = PWM_PON(PWM_CUENTA_VALOR_POS, milesimas);
            break;
    }
}

int pwm_fin(uintptr_t base) {
    uint32_t fin = PWM_REG(base, PWM_ESTADO_OFS);
    PWM_REG(base, PWM_ESTADO_OFS) = 0; // Borramos FIN
    return fin;
}
