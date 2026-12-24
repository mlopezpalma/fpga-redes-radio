/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "detector_bin.h"

int detector_bin_comprueba(uintptr_t base)
{
    return DETECTOR_BIN_REG(base, DETECTOR_BIN_ID_OFS) == DETECTOR_BIN_ID ? 0 : -1;
}

uint32_t detector_bin_ctrl_en(uintptr_t base)
{
    return DETECTOR_BIN_CAMPO(DETECTOR_BIN_REG(base, DETECTOR_BIN_CTRL_OFS), DETECTOR_BIN_CTRL_EN);
}

void detector_bin_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = DETECTOR_BIN_REG(base, DETECTOR_BIN_CTRL_OFS);   /* un w1c a 1 se borraría */
    DETECTOR_BIN_REG(base, DETECTOR_BIN_CTRL_OFS) = (r & ~DETECTOR_BIN_CTRL_EN_MSK) | DETECTOR_BIN_PON(DETECTOR_BIN_CTRL_EN, v);
}

uint32_t detector_bin_ctrl_irq_en(uintptr_t base)
{
    return DETECTOR_BIN_CAMPO(DETECTOR_BIN_REG(base, DETECTOR_BIN_CTRL_OFS), DETECTOR_BIN_CTRL_IRQ_EN);
}

void detector_bin_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = DETECTOR_BIN_REG(base, DETECTOR_BIN_CTRL_OFS);   /* un w1c a 1 se borraría */
    DETECTOR_BIN_REG(base, DETECTOR_BIN_CTRL_OFS) = (r & ~DETECTOR_BIN_CTRL_IRQ_EN_MSK) | DETECTOR_BIN_PON(DETECTOR_BIN_CTRL_IRQ_EN, v);
}

uint32_t detector_bin_forma_onehot(uintptr_t base)
{
    return DETECTOR_BIN_CAMPO(DETECTOR_BIN_REG(base, DETECTOR_BIN_FORMA_OFS), DETECTOR_BIN_FORMA_ONEHOT);
}

uint32_t detector_bin_estado_visto(uintptr_t base)
{
    return DETECTOR_BIN_CAMPO(DETECTOR_BIN_REG(base, DETECTOR_BIN_ESTADO_OFS), DETECTOR_BIN_ESTADO_VISTO);
}

void detector_bin_borra_estado_visto(uintptr_t base)
{
    DETECTOR_BIN_REG(base, DETECTOR_BIN_ESTADO_OFS) = DETECTOR_BIN_ESTADO_VISTO_MSK;
}
