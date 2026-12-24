/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "mac_doble.h"

int mac_doble_comprueba(uintptr_t base)
{
    return MAC_DOBLE_REG(base, MAC_DOBLE_ID_OFS) == MAC_DOBLE_ID ? 0 : -1;
}

uint32_t mac_doble_ctrl_desp(uintptr_t base)
{
    return MAC_DOBLE_CAMPO(MAC_DOBLE_REG(base, MAC_DOBLE_CTRL_OFS), MAC_DOBLE_CTRL_DESP);
}

void mac_doble_pon_ctrl_desp(uintptr_t base, uint32_t v)
{
    uint32_t r = MAC_DOBLE_REG(base, MAC_DOBLE_CTRL_OFS);   /* un w1c a 1 se borraría */
    MAC_DOBLE_REG(base, MAC_DOBLE_CTRL_OFS) = (r & ~MAC_DOBLE_CTRL_DESP_MSK) | MAC_DOBLE_PON(MAC_DOBLE_CTRL_DESP, v);
}

uint32_t mac_doble_ctrl_relu(uintptr_t base)
{
    return MAC_DOBLE_CAMPO(MAC_DOBLE_REG(base, MAC_DOBLE_CTRL_OFS), MAC_DOBLE_CTRL_RELU);
}

void mac_doble_pon_ctrl_relu(uintptr_t base, uint32_t v)
{
    uint32_t r = MAC_DOBLE_REG(base, MAC_DOBLE_CTRL_OFS);   /* un w1c a 1 se borraría */
    MAC_DOBLE_REG(base, MAC_DOBLE_CTRL_OFS) = (r & ~MAC_DOBLE_CTRL_RELU_MSK) | MAC_DOBLE_PON(MAC_DOBLE_CTRL_RELU, v);
}

uint32_t mac_doble_ctrl_irq_en(uintptr_t base)
{
    return MAC_DOBLE_CAMPO(MAC_DOBLE_REG(base, MAC_DOBLE_CTRL_OFS), MAC_DOBLE_CTRL_IRQ_EN);
}

void mac_doble_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = MAC_DOBLE_REG(base, MAC_DOBLE_CTRL_OFS);   /* un w1c a 1 se borraría */
    MAC_DOBLE_REG(base, MAC_DOBLE_CTRL_OFS) = (r & ~MAC_DOBLE_CTRL_IRQ_EN_MSK) | MAC_DOBLE_PON(MAC_DOBLE_CTRL_IRQ_EN, v);
}

uint32_t mac_doble_estado_y(uintptr_t base)
{
    return MAC_DOBLE_CAMPO(MAC_DOBLE_REG(base, MAC_DOBLE_ESTADO_OFS), MAC_DOBLE_ESTADO_Y);
}

void mac_doble_borra_estado_y(uintptr_t base)
{
    MAC_DOBLE_REG(base, MAC_DOBLE_ESTADO_OFS) = MAC_DOBLE_ESTADO_Y_MSK;
}

uint32_t mac_doble_estado_desb(uintptr_t base)
{
    return MAC_DOBLE_CAMPO(MAC_DOBLE_REG(base, MAC_DOBLE_ESTADO_OFS), MAC_DOBLE_ESTADO_DESB);
}

void mac_doble_borra_estado_desb(uintptr_t base)
{
    MAC_DOBLE_REG(base, MAC_DOBLE_ESTADO_OFS) = MAC_DOBLE_ESTADO_DESB_MSK;
}

uint32_t mac_doble_ocupacion_valor(uintptr_t base)
{
    return MAC_DOBLE_CAMPO(MAC_DOBLE_REG(base, MAC_DOBLE_OCUPACION_OFS), MAC_DOBLE_OCUPACION_VALOR);
}
