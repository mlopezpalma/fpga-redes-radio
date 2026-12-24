/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "red_mod.h"

int red_mod_comprueba(uintptr_t base)
{
    return RED_MOD_REG(base, RED_MOD_ID_OFS) == RED_MOD_ID ? 0 : -1;
}

uint32_t red_mod_ctrl_irq_en(uintptr_t base)
{
    return RED_MOD_CAMPO(RED_MOD_REG(base, RED_MOD_CTRL_OFS), RED_MOD_CTRL_IRQ_EN);
}

void red_mod_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = RED_MOD_REG(base, RED_MOD_CTRL_OFS);   /* un w1c a 1 se borraría */
    RED_MOD_REG(base, RED_MOD_CTRL_OFS) = (r & ~RED_MOD_CTRL_IRQ_EN_MSK) | RED_MOD_PON(RED_MOD_CTRL_IRQ_EN, v);
}

uint32_t red_mod_estado_res(uintptr_t base)
{
    return RED_MOD_CAMPO(RED_MOD_REG(base, RED_MOD_ESTADO_OFS), RED_MOD_ESTADO_RES);
}

void red_mod_borra_estado_res(uintptr_t base)
{
    RED_MOD_REG(base, RED_MOD_ESTADO_OFS) = RED_MOD_ESTADO_RES_MSK;
}

uint32_t red_mod_estado_desb(uintptr_t base)
{
    return RED_MOD_CAMPO(RED_MOD_REG(base, RED_MOD_ESTADO_OFS), RED_MOD_ESTADO_DESB);
}

void red_mod_borra_estado_desb(uintptr_t base)
{
    RED_MOD_REG(base, RED_MOD_ESTADO_OFS) = RED_MOD_ESTADO_DESB_MSK;
}

uint32_t red_mod_estado_listo(uintptr_t base)
{
    return RED_MOD_CAMPO(RED_MOD_REG(base, RED_MOD_ESTADO_OFS), RED_MOD_ESTADO_LISTO);
}

uint32_t red_mod_ocupacion_valor(uintptr_t base)
{
    return RED_MOD_CAMPO(RED_MOD_REG(base, RED_MOD_OCUPACION_OFS), RED_MOD_OCUPACION_VALOR);
}
