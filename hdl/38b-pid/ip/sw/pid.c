/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "pid.h"

int pid_comprueba(uintptr_t base)
{
    return PID_REG(base, PID_ID_OFS) == PID_ID ? 0 : -1;
}

uint32_t pid_ctrl_aw(uintptr_t base)
{
    return PID_CAMPO(PID_REG(base, PID_CTRL_OFS), PID_CTRL_AW);
}

void pid_pon_ctrl_aw(uintptr_t base, uint32_t v)
{
    uint32_t r = PID_REG(base, PID_CTRL_OFS);   /* un w1c a 1 se borraría */
    PID_REG(base, PID_CTRL_OFS) = (r & ~PID_CTRL_AW_MSK) | PID_PON(PID_CTRL_AW, v);
}

uint32_t pid_cons_valor(uintptr_t base)
{
    return PID_CAMPO(PID_REG(base, PID_CONS_OFS), PID_CONS_VALOR);
}

void pid_pon_cons_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PID_REG(base, PID_CONS_OFS);   /* un w1c a 1 se borraría */
    PID_REG(base, PID_CONS_OFS) = (r & ~PID_CONS_VALOR_MSK) | PID_PON(PID_CONS_VALOR, v);
}

uint32_t pid_kp_valor(uintptr_t base)
{
    return PID_CAMPO(PID_REG(base, PID_KP_OFS), PID_KP_VALOR);
}

void pid_pon_kp_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PID_REG(base, PID_KP_OFS);   /* un w1c a 1 se borraría */
    PID_REG(base, PID_KP_OFS) = (r & ~PID_KP_VALOR_MSK) | PID_PON(PID_KP_VALOR, v);
}

uint32_t pid_ki_valor(uintptr_t base)
{
    return PID_CAMPO(PID_REG(base, PID_KI_OFS), PID_KI_VALOR);
}

void pid_pon_ki_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PID_REG(base, PID_KI_OFS);   /* un w1c a 1 se borraría */
    PID_REG(base, PID_KI_OFS) = (r & ~PID_KI_VALOR_MSK) | PID_PON(PID_KI_VALOR, v);
}

uint32_t pid_kd_valor(uintptr_t base)
{
    return PID_CAMPO(PID_REG(base, PID_KD_OFS), PID_KD_VALOR);
}

void pid_pon_kd_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PID_REG(base, PID_KD_OFS);   /* un w1c a 1 se borraría */
    PID_REG(base, PID_KD_OFS) = (r & ~PID_KD_VALOR_MSK) | PID_PON(PID_KD_VALOR, v);
}

uint32_t pid_estado_ocupacion(uintptr_t base)
{
    return PID_CAMPO(PID_REG(base, PID_ESTADO_OFS), PID_ESTADO_OCUPACION);
}

uint32_t pid_estado_desb(uintptr_t base)
{
    return PID_CAMPO(PID_REG(base, PID_ESTADO_OFS), PID_ESTADO_DESB);
}

void pid_borra_estado_desb(uintptr_t base)
{
    PID_REG(base, PID_ESTADO_OFS) = PID_ESTADO_DESB_MSK;
}
