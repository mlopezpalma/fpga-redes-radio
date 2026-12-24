/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "punto.h"

int punto_comprueba(uintptr_t base)
{
    return PUNTO_REG(base, PUNTO_ID_OFS) == PUNTO_ID ? 0 : -1;
}

void punto_dispara_ctrl_borra(uintptr_t base)
{
    PUNTO_REG(base, PUNTO_CTRL_OFS) = PUNTO_CTRL_BORRA_MSK;
}

uint32_t punto_a_valor(uintptr_t base)
{
    return PUNTO_REG(base, PUNTO_A_OFS);
}

void punto_pon_a_valor(uintptr_t base, uint32_t v)
{
    PUNTO_REG(base, PUNTO_A_OFS) = v;
}

uint32_t punto_b_valor(uintptr_t base)
{
    return PUNTO_REG(base, PUNTO_B_OFS);
}

void punto_pon_b_valor(uintptr_t base, uint32_t v)
{
    PUNTO_REG(base, PUNTO_B_OFS) = v;
}

uint32_t punto_acc_valor(uintptr_t base)
{
    return PUNTO_REG(base, PUNTO_ACC_OFS);
}

uint32_t punto_n_valor(uintptr_t base)
{
    return PUNTO_REG(base, PUNTO_N_OFS);
}

uint32_t punto_despl_valor(uintptr_t base)
{
    return PUNTO_CAMPO(PUNTO_REG(base, PUNTO_DESPL_OFS), PUNTO_DESPL_VALOR);
}

void punto_pon_despl_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = PUNTO_REG(base, PUNTO_DESPL_OFS);   /* un w1c a 1 se borraría */
    PUNTO_REG(base, PUNTO_DESPL_OFS) = (r & ~PUNTO_DESPL_VALOR_MSK) | PUNTO_PON(PUNTO_DESPL_VALOR, v);
}

uint32_t punto_res_valor(uintptr_t base)
{
    return PUNTO_CAMPO(PUNTO_REG(base, PUNTO_RES_OFS), PUNTO_RES_VALOR);
}
