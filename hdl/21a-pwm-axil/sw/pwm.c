/* 21a-pwm-axil: controlador mínimo del periférico, igual para cualquier
 * procesador: Cortex-A53 de la Kria, Cortex-A9 del HPS, MicroBlaze V,
 * Nios V o el VexRiscv de LiteX. Solo cambia la dirección base. */
#include "pwm.h"

int pwm_inicia(uintptr_t base, uint8_t presc, uint16_t periodo)
{
    if (PWM_REG(base, PWM_ID_OFS) != PWM_ID_RESET)
        return -1;                         /* no es este periférico */
    PWM_REG(base, PWM_CTRL_OFS) = 0;       /* parado: cuenta a 0 */
    PWM_REG(base, PWM_PERIODO_OFS) = periodo;
    PWM_REG(base, PWM_ESTADO_OFS) = PWM_ESTADO_FIN_MSK;   /* w1c */
    PWM_REG(base, PWM_CTRL_OFS) = PWM_PON(PWM_CTRL_PRESC, presc)
                                | PWM_CTRL_EN_MSK;
    return 0;
}

void pwm_trabajo(uintptr_t base, unsigned canal, uint16_t cmp)
{
    PWM_REG(base, PWM_CMP0_OFS + 4u * (canal & 3u)) = cmp;
}

/* espera el fin de periodo por sondeo y lo borra; devuelve las lecturas */
unsigned pwm_espera_fin(uintptr_t base)
{
    unsigned n = 0;
    do {
        n++;
    } while (!(PWM_REG(base, PWM_ESTADO_OFS) & PWM_ESTADO_FIN_MSK));
    PWM_REG(base, PWM_ESTADO_OFS) = PWM_ESTADO_FIN_MSK;
    return n;
}
