/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 32a-vga-timing: Temporización de vídeo VGA. Igual en cualquier procesador: solo cambia la base. */
#ifndef VGA_TIMING_H
#define VGA_TIMING_H
#include <stdint.h>

#define VGA_TIMING_TAMANO 0x10u
#define VGA_TIMING_ID 0x32A00100u

/* ID: Identificador: 32A, versión 1.0 */
#define VGA_TIMING_ID_OFS 0x00u
#define VGA_TIMING_ID_RESET 0x32A00100u

/* CTRL: Control */
#define VGA_TIMING_CTRL_OFS 0x04u
#define VGA_TIMING_CTRL_EN_POS 0u
#define VGA_TIMING_CTRL_EN_MSK 0x00000001u

/* acceso: base es la dirección del periférico para el procesador */
#define VGA_TIMING_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define VGA_TIMING_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define VGA_TIMING_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un vga_timing de esta versión; -1 si no */
int vga_timing_comprueba(uintptr_t base);
uint32_t vga_timing_ctrl_en(uintptr_t base);
void vga_timing_pon_ctrl_en(uintptr_t base, uint32_t v);

#endif
