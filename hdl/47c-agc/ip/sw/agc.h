/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 47c-agc: Control automático de ganancia. Igual en cualquier procesador: solo cambia la base. */
#ifndef AGC_H
#define AGC_H
#include <stdint.h>

#define AGC_TAMANO 0x10u
#define AGC_ID 0x47C00100u

/* ID: Identificador: 47C, versión 1.0 */
#define AGC_ID_OFS 0x00u
#define AGC_ID_RESET 0x47C00100u

/* CTRL: Control */
#define AGC_CTRL_OFS 0x04u
#define AGC_CTRL_EN_POS 0u
#define AGC_CTRL_EN_MSK 0x00000001u

/* GAN: Ganancia actual (2^GF = 1) */
#define AGC_GAN_OFS 0x08u
#define AGC_GAN_VALOR_POS 0u
#define AGC_GAN_VALOR_MSK 0x0000FFFFu

/* acceso: base es la dirección del periférico para el procesador */
#define AGC_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define AGC_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define AGC_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un agc de esta versión; -1 si no */
int agc_comprueba(uintptr_t base);
uint32_t agc_ctrl_en(uintptr_t base);
void agc_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t agc_gan_valor(uintptr_t base);

#endif
