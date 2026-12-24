/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "cnn.h"

int cnn_comprueba(uintptr_t base)
{
    return CNN_REG(base, CNN_ID_OFS) == CNN_ID ? 0 : -1;
}

uint32_t cnn_ctrl_irq_en(uintptr_t base)
{
    return CNN_CAMPO(CNN_REG(base, CNN_CTRL_OFS), CNN_CTRL_IRQ_EN);
}

void cnn_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = CNN_REG(base, CNN_CTRL_OFS);   /* un w1c a 1 se borraría */
    CNN_REG(base, CNN_CTRL_OFS) = (r & ~CNN_CTRL_IRQ_EN_MSK) | CNN_PON(CNN_CTRL_IRQ_EN, v);
}

uint32_t cnn_estado_car(uintptr_t base)
{
    return CNN_CAMPO(CNN_REG(base, CNN_ESTADO_OFS), CNN_ESTADO_CAR);
}

void cnn_borra_estado_car(uintptr_t base)
{
    CNN_REG(base, CNN_ESTADO_OFS) = CNN_ESTADO_CAR_MSK;
}

uint32_t cnn_estado_desb(uintptr_t base)
{
    return CNN_CAMPO(CNN_REG(base, CNN_ESTADO_OFS), CNN_ESTADO_DESB);
}

void cnn_borra_estado_desb(uintptr_t base)
{
    CNN_REG(base, CNN_ESTADO_OFS) = CNN_ESTADO_DESB_MSK;
}

uint32_t cnn_ocupacion_valor(uintptr_t base)
{
    return CNN_CAMPO(CNN_REG(base, CNN_OCUPACION_OFS), CNN_OCUPACION_VALOR);
}
