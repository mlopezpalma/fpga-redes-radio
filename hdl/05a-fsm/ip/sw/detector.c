/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "detector.h"

int detector_comprueba(uintptr_t base)
{
    return DETECTOR_REG(base, DETECTOR_ID_OFS) == DETECTOR_ID ? 0 : -1;
}

uint32_t detector_ctrl_en(uintptr_t base)
{
    return DETECTOR_CAMPO(DETECTOR_REG(base, DETECTOR_CTRL_OFS), DETECTOR_CTRL_EN);
}

void detector_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = DETECTOR_REG(base, DETECTOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    DETECTOR_REG(base, DETECTOR_CTRL_OFS) = (r & ~DETECTOR_CTRL_EN_MSK) | DETECTOR_PON(DETECTOR_CTRL_EN, v);
}

uint32_t detector_ctrl_irq_en(uintptr_t base)
{
    return DETECTOR_CAMPO(DETECTOR_REG(base, DETECTOR_CTRL_OFS), DETECTOR_CTRL_IRQ_EN);
}

void detector_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = DETECTOR_REG(base, DETECTOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    DETECTOR_REG(base, DETECTOR_CTRL_OFS) = (r & ~DETECTOR_CTRL_IRQ_EN_MSK) | DETECTOR_PON(DETECTOR_CTRL_IRQ_EN, v);
}

uint32_t detector_forma_onehot(uintptr_t base)
{
    return DETECTOR_CAMPO(DETECTOR_REG(base, DETECTOR_FORMA_OFS), DETECTOR_FORMA_ONEHOT);
}

uint32_t detector_estado_visto(uintptr_t base)
{
    return DETECTOR_CAMPO(DETECTOR_REG(base, DETECTOR_ESTADO_OFS), DETECTOR_ESTADO_VISTO);
}

void detector_borra_estado_visto(uintptr_t base)
{
    DETECTOR_REG(base, DETECTOR_ESTADO_OFS) = DETECTOR_ESTADO_VISTO_MSK;
}
