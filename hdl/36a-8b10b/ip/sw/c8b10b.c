/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "c8b10b.h"

int c8b10b_comprueba(uintptr_t base)
{
    return C8B10B_REG(base, C8B10B_ID_OFS) == C8B10B_ID ? 0 : -1;
}

uint32_t c8b10b_ctrl_irq_en(uintptr_t base)
{
    return C8B10B_CAMPO(C8B10B_REG(base, C8B10B_CTRL_OFS), C8B10B_CTRL_IRQ_EN);
}

void c8b10b_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = C8B10B_REG(base, C8B10B_CTRL_OFS);   /* un w1c a 1 se borraría */
    C8B10B_REG(base, C8B10B_CTRL_OFS) = (r & ~C8B10B_CTRL_IRQ_EN_MSK) | C8B10B_PON(C8B10B_CTRL_IRQ_EN, v);
}

uint32_t c8b10b_estado_err_cod(uintptr_t base)
{
    return C8B10B_CAMPO(C8B10B_REG(base, C8B10B_ESTADO_OFS), C8B10B_ESTADO_ERR_COD);
}

void c8b10b_borra_estado_err_cod(uintptr_t base)
{
    C8B10B_REG(base, C8B10B_ESTADO_OFS) = C8B10B_ESTADO_ERR_COD_MSK;
}

uint32_t c8b10b_estado_err_disp(uintptr_t base)
{
    return C8B10B_CAMPO(C8B10B_REG(base, C8B10B_ESTADO_OFS), C8B10B_ESTADO_ERR_DISP);
}

void c8b10b_borra_estado_err_disp(uintptr_t base)
{
    C8B10B_REG(base, C8B10B_ESTADO_OFS) = C8B10B_ESTADO_ERR_DISP_MSK;
}

uint32_t c8b10b_estado_ocup_cod(uintptr_t base)
{
    return C8B10B_CAMPO(C8B10B_REG(base, C8B10B_ESTADO_OFS), C8B10B_ESTADO_OCUP_COD);
}

uint32_t c8b10b_estado_ocup_dec(uintptr_t base)
{
    return C8B10B_CAMPO(C8B10B_REG(base, C8B10B_ESTADO_OFS), C8B10B_ESTADO_OCUP_DEC);
}
