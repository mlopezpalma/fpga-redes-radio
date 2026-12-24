/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "mod_qpsk.h"

int mod_qpsk_comprueba(uintptr_t base)
{
    return MOD_QPSK_REG(base, MOD_QPSK_ID_OFS) == MOD_QPSK_ID ? 0 : -1;
}

uint32_t mod_qpsk_ctrl_en(uintptr_t base)
{
    return MOD_QPSK_CAMPO(MOD_QPSK_REG(base, MOD_QPSK_CTRL_OFS), MOD_QPSK_CTRL_EN);
}

void mod_qpsk_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = MOD_QPSK_REG(base, MOD_QPSK_CTRL_OFS);   /* un w1c a 1 se borraría */
    MOD_QPSK_REG(base, MOD_QPSK_CTRL_OFS) = (r & ~MOD_QPSK_CTRL_EN_MSK) | MOD_QPSK_PON(MOD_QPSK_CTRL_EN, v);
}

uint32_t mod_qpsk_estado_subd(uintptr_t base)
{
    return MOD_QPSK_CAMPO(MOD_QPSK_REG(base, MOD_QPSK_ESTADO_OFS), MOD_QPSK_ESTADO_SUBD);
}

void mod_qpsk_borra_estado_subd(uintptr_t base)
{
    MOD_QPSK_REG(base, MOD_QPSK_ESTADO_OFS) = MOD_QPSK_ESTADO_SUBD_MSK;
}

uint32_t mod_qpsk_estado_desb(uintptr_t base)
{
    return MOD_QPSK_CAMPO(MOD_QPSK_REG(base, MOD_QPSK_ESTADO_OFS), MOD_QPSK_ESTADO_DESB);
}

void mod_qpsk_borra_estado_desb(uintptr_t base)
{
    MOD_QPSK_REG(base, MOD_QPSK_ESTADO_OFS) = MOD_QPSK_ESTADO_DESB_MSK;
}

uint32_t mod_qpsk_estado_ocupacion(uintptr_t base)
{
    return MOD_QPSK_CAMPO(MOD_QPSK_REG(base, MOD_QPSK_ESTADO_OFS), MOD_QPSK_ESTADO_OCUPACION);
}
