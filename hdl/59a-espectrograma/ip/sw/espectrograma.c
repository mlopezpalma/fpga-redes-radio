/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "espectrograma.h"

int espectrograma_comprueba(uintptr_t base)
{
    return ESPECTROGRAMA_REG(base, ESPECTROGRAMA_ID_OFS) == ESPECTROGRAMA_ID ? 0 : -1;
}

uint32_t espectrograma_ctrl_en(uintptr_t base)
{
    return ESPECTROGRAMA_CAMPO(ESPECTROGRAMA_REG(base, ESPECTROGRAMA_CTRL_OFS), ESPECTROGRAMA_CTRL_EN);
}

void espectrograma_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = ESPECTROGRAMA_REG(base, ESPECTROGRAMA_CTRL_OFS);   /* un w1c a 1 se borraría */
    ESPECTROGRAMA_REG(base, ESPECTROGRAMA_CTRL_OFS) = (r & ~ESPECTROGRAMA_CTRL_EN_MSK) | ESPECTROGRAMA_PON(ESPECTROGRAMA_CTRL_EN, v);
}

uint32_t espectrograma_ctrl_irq_en(uintptr_t base)
{
    return ESPECTROGRAMA_CAMPO(ESPECTROGRAMA_REG(base, ESPECTROGRAMA_CTRL_OFS), ESPECTROGRAMA_CTRL_IRQ_EN);
}

void espectrograma_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = ESPECTROGRAMA_REG(base, ESPECTROGRAMA_CTRL_OFS);   /* un w1c a 1 se borraría */
    ESPECTROGRAMA_REG(base, ESPECTROGRAMA_CTRL_OFS) = (r & ~ESPECTROGRAMA_CTRL_IRQ_EN_MSK) | ESPECTROGRAMA_PON(ESPECTROGRAMA_CTRL_IRQ_EN, v);
}

uint32_t espectrograma_estado_trama(uintptr_t base)
{
    return ESPECTROGRAMA_CAMPO(ESPECTROGRAMA_REG(base, ESPECTROGRAMA_ESTADO_OFS), ESPECTROGRAMA_ESTADO_TRAMA);
}

void espectrograma_borra_estado_trama(uintptr_t base)
{
    ESPECTROGRAMA_REG(base, ESPECTROGRAMA_ESTADO_OFS) = ESPECTROGRAMA_ESTADO_TRAMA_MSK;
}

uint32_t espectrograma_estado_desb(uintptr_t base)
{
    return ESPECTROGRAMA_CAMPO(ESPECTROGRAMA_REG(base, ESPECTROGRAMA_ESTADO_OFS), ESPECTROGRAMA_ESTADO_DESB);
}

void espectrograma_borra_estado_desb(uintptr_t base)
{
    ESPECTROGRAMA_REG(base, ESPECTROGRAMA_ESTADO_OFS) = ESPECTROGRAMA_ESTADO_DESB_MSK;
}

uint32_t espectrograma_ocupacion_valor(uintptr_t base)
{
    return ESPECTROGRAMA_CAMPO(ESPECTROGRAMA_REG(base, ESPECTROGRAMA_OCUPACION_OFS), ESPECTROGRAMA_OCUPACION_VALOR);
}
