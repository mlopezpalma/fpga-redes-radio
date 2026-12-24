/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "sonometro.h"

int sonometro_comprueba(uintptr_t base)
{
    return SONOMETRO_REG(base, SONOMETRO_ID_OFS) == SONOMETRO_ID ? 0 : -1;
}

uint32_t sonometro_ctrl_irq_en(uintptr_t base)
{
    return SONOMETRO_CAMPO(SONOMETRO_REG(base, SONOMETRO_CTRL_OFS), SONOMETRO_CTRL_IRQ_EN);
}

void sonometro_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = SONOMETRO_REG(base, SONOMETRO_CTRL_OFS);   /* un w1c a 1 se borraría */
    SONOMETRO_REG(base, SONOMETRO_CTRL_OFS) = (r & ~SONOMETRO_CTRL_IRQ_EN_MSK) | SONOMETRO_PON(SONOMETRO_CTRL_IRQ_EN, v);
}

uint32_t sonometro_estado_nuevo(uintptr_t base)
{
    return SONOMETRO_CAMPO(SONOMETRO_REG(base, SONOMETRO_ESTADO_OFS), SONOMETRO_ESTADO_NUEVO);
}

void sonometro_borra_estado_nuevo(uintptr_t base)
{
    SONOMETRO_REG(base, SONOMETRO_ESTADO_OFS) = SONOMETRO_ESTADO_NUEVO_MSK;
}

uint32_t sonometro_estado_desb(uintptr_t base)
{
    return SONOMETRO_CAMPO(SONOMETRO_REG(base, SONOMETRO_ESTADO_OFS), SONOMETRO_ESTADO_DESB);
}

void sonometro_borra_estado_desb(uintptr_t base)
{
    SONOMETRO_REG(base, SONOMETRO_ESTADO_OFS) = SONOMETRO_ESTADO_DESB_MSK;
}

uint32_t sonometro_nivel_valor(uintptr_t base)
{
    return SONOMETRO_CAMPO(SONOMETRO_REG(base, SONOMETRO_NIVEL_OFS), SONOMETRO_NIVEL_VALOR);
}

uint32_t sonometro_ventana_valor(uintptr_t base)
{
    return SONOMETRO_REG(base, SONOMETRO_VENTANA_OFS);
}
