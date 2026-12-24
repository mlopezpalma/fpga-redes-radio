/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "mac.h"

int mac_comprueba(uintptr_t base)
{
    return MAC_REG(base, MAC_ID_OFS) == MAC_ID ? 0 : -1;
}

void mac_dispara_ctrl_acumula(uintptr_t base)
{
    MAC_REG(base, MAC_CTRL_OFS) = MAC_CTRL_ACUMULA_MSK;
}

void mac_dispara_ctrl_borra(uintptr_t base)
{
    MAC_REG(base, MAC_CTRL_OFS) = MAC_CTRL_BORRA_MSK;
}

uint32_t mac_a_valor(uintptr_t base)
{
    return MAC_REG(base, MAC_A_OFS);
}

void mac_pon_a_valor(uintptr_t base, uint32_t v)
{
    MAC_REG(base, MAC_A_OFS) = v;
}

uint32_t mac_b_valor(uintptr_t base)
{
    return MAC_REG(base, MAC_B_OFS);
}

void mac_pon_b_valor(uintptr_t base, uint32_t v)
{
    MAC_REG(base, MAC_B_OFS) = v;
}

uint32_t mac_prod_valor(uintptr_t base)
{
    return MAC_REG(base, MAC_PROD_OFS);
}

uint32_t mac_acc_valor(uintptr_t base)
{
    return MAC_REG(base, MAC_ACC_OFS);
}

uint32_t mac_n_valor(uintptr_t base)
{
    return MAC_REG(base, MAC_N_OFS);
}
