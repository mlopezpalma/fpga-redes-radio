/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "i2s.h"

int i2s_comprueba(uintptr_t base)
{
    return I2S_REG(base, I2S_ID_OFS) == I2S_ID ? 0 : -1;
}

uint32_t i2s_ctrl_en(uintptr_t base)
{
    return I2S_CAMPO(I2S_REG(base, I2S_CTRL_OFS), I2S_CTRL_EN);
}

void i2s_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = I2S_REG(base, I2S_CTRL_OFS);   /* un w1c a 1 se borraría */
    I2S_REG(base, I2S_CTRL_OFS) = (r & ~I2S_CTRL_EN_MSK) | I2S_PON(I2S_CTRL_EN, v);
}

uint32_t i2s_ctrl_irq_en(uintptr_t base)
{
    return I2S_CAMPO(I2S_REG(base, I2S_CTRL_OFS), I2S_CTRL_IRQ_EN);
}

void i2s_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = I2S_REG(base, I2S_CTRL_OFS);   /* un w1c a 1 se borraría */
    I2S_REG(base, I2S_CTRL_OFS) = (r & ~I2S_CTRL_IRQ_EN_MSK) | I2S_PON(I2S_CTRL_IRQ_EN, v);
}

uint32_t i2s_estado_subd(uintptr_t base)
{
    return I2S_CAMPO(I2S_REG(base, I2S_ESTADO_OFS), I2S_ESTADO_SUBD);
}

void i2s_borra_estado_subd(uintptr_t base)
{
    I2S_REG(base, I2S_ESTADO_OFS) = I2S_ESTADO_SUBD_MSK;
}

uint32_t i2s_estado_desb(uintptr_t base)
{
    return I2S_CAMPO(I2S_REG(base, I2S_ESTADO_OFS), I2S_ESTADO_DESB);
}

void i2s_borra_estado_desb(uintptr_t base)
{
    I2S_REG(base, I2S_ESTADO_OFS) = I2S_ESTADO_DESB_MSK;
}

uint32_t i2s_estado_ocup_tx(uintptr_t base)
{
    return I2S_CAMPO(I2S_REG(base, I2S_ESTADO_OFS), I2S_ESTADO_OCUP_TX);
}
