/* 21a-pwm-axil: funciones del controlador (pwm.c) */
#ifndef PWM_H
#define PWM_H
#include <stdint.h>
#include "pwm_regs.h"

int pwm_inicia(uintptr_t base, uint8_t presc, uint16_t periodo);
void pwm_trabajo(uintptr_t base, unsigned canal, uint16_t cmp);
unsigned pwm_espera_fin(uintptr_t base);
#endif
