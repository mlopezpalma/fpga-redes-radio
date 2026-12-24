/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 36a-8b10b: Codificador y decodificador 8b/10b. Igual en cualquier procesador: solo cambia la base. */
#ifndef C8B10B_H
#define C8B10B_H
#include <stdint.h>

#define C8B10B_TAMANO 0x10u
#define C8B10B_ID 0x36A00100u

/* ID: Identificador: 36A, versión 1.0 */
#define C8B10B_ID_OFS 0x00u
#define C8B10B_ID_RESET 0x36A00100u

/* CTRL: Control */
#define C8B10B_CTRL_OFS 0x04u
#define C8B10B_CTRL_IRQ_EN_POS 0u
#define C8B10B_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Errores del decodificador (escribir 1 borra) y ocupación de los FIFO */
#define C8B10B_ESTADO_OFS 0x08u
#define C8B10B_ESTADO_ERR_COD_POS 16u
#define C8B10B_ESTADO_ERR_COD_MSK 0x00010000u
#define C8B10B_ESTADO_ERR_DISP_POS 17u
#define C8B10B_ESTADO_ERR_DISP_MSK 0x00020000u
#define C8B10B_ESTADO_OCUP_COD_POS 18u
#define C8B10B_ESTADO_OCUP_COD_MSK 0x007C0000u
#define C8B10B_ESTADO_OCUP_DEC_POS 8u
#define C8B10B_ESTADO_OCUP_DEC_MSK 0x00001F00u

/* acceso: base es la dirección del periférico para el procesador */
#define C8B10B_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define C8B10B_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define C8B10B_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un c8b10b de esta versión; -1 si no */
int c8b10b_comprueba(uintptr_t base);
uint32_t c8b10b_ctrl_irq_en(uintptr_t base);
void c8b10b_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t c8b10b_estado_err_cod(uintptr_t base);
void c8b10b_borra_estado_err_cod(uintptr_t base);
uint32_t c8b10b_estado_err_disp(uintptr_t base);
void c8b10b_borra_estado_err_disp(uintptr_t base);
uint32_t c8b10b_estado_ocup_cod(uintptr_t base);
uint32_t c8b10b_estado_ocup_dec(uintptr_t base);

#endif
