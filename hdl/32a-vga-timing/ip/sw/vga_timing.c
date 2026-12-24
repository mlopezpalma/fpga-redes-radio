/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "vga_timing.h"

int vga_timing_comprueba(uintptr_t base)
{
    return VGA_TIMING_REG(base, VGA_TIMING_ID_OFS) == VGA_TIMING_ID ? 0 : -1;
}

uint32_t vga_timing_ctrl_en(uintptr_t base)
{
    return VGA_TIMING_CAMPO(VGA_TIMING_REG(base, VGA_TIMING_CTRL_OFS), VGA_TIMING_CTRL_EN);
}

void vga_timing_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = VGA_TIMING_REG(base, VGA_TIMING_CTRL_OFS);   /* un w1c a 1 se borraría */
    VGA_TIMING_REG(base, VGA_TIMING_CTRL_OFS) = (r & ~VGA_TIMING_CTRL_EN_MSK) | VGA_TIMING_PON(VGA_TIMING_CTRL_EN, v);
}
