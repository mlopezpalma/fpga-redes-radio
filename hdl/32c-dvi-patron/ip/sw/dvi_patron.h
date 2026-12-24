/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 32c-dvi-patron: Generador de patrón DVI. Igual en cualquier procesador: solo cambia la base. */
#ifndef DVI_PATRON_H
#define DVI_PATRON_H
#include <stdint.h>

#define DVI_PATRON_TAMANO 0x10u
#define DVI_PATRON_ID 0x32C00100u

/* ID: Identificador: 32C, versión 1.0 */
#define DVI_PATRON_ID_OFS 0x00u
#define DVI_PATRON_ID_RESET 0x32C00100u

/* CTRL: Control */
#define DVI_PATRON_CTRL_OFS 0x04u
#define DVI_PATRON_CTRL_EN_POS 0u
#define DVI_PATRON_CTRL_EN_MSK 0x00000001u

/* PATRON: Patrón de prueba (0 a 3) */
#define DVI_PATRON_PATRON_OFS 0x08u
#define DVI_PATRON_PATRON_VALOR_POS 0u
#define DVI_PATRON_PATRON_VALOR_MSK 0x00000003u

/* acceso: base es la dirección del periférico para el procesador */
#define DVI_PATRON_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define DVI_PATRON_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define DVI_PATRON_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un dvi_patron de esta versión; -1 si no */
int dvi_patron_comprueba(uintptr_t base);
uint32_t dvi_patron_ctrl_en(uintptr_t base);
void dvi_patron_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t dvi_patron_patron_valor(uintptr_t base);
void dvi_patron_pon_patron_valor(uintptr_t base, uint32_t v);

#endif
