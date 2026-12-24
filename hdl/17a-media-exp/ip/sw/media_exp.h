/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 17a-media-exp: Media exponencial con signo. Igual en cualquier procesador: solo cambia la base. */
#ifndef MEDIA_EXP_H
#define MEDIA_EXP_H
#include <stdint.h>

#define MEDIA_EXP_TAMANO 0x10u
#define MEDIA_EXP_ID 0x17A00100u

/* ID: Identificador: 17A, versión 1.0 */
#define MEDIA_EXP_ID_OFS 0x00u
#define MEDIA_EXP_ID_RESET 0x17A00100u

/* CTRL: Control */
#define MEDIA_EXP_CTRL_OFS 0x04u
#define MEDIA_EXP_CTRL_RESET 0x00000001u
#define MEDIA_EXP_CTRL_EN_POS 0u
#define MEDIA_EXP_CTRL_EN_MSK 0x00000001u

/* K: alfa = 2^-K */
#define MEDIA_EXP_K_OFS 0x08u
#define MEDIA_EXP_K_RESET 0x00000004u
#define MEDIA_EXP_K_VALOR_POS 0u
#define MEDIA_EXP_K_VALOR_MSK 0x000000FFu

/* OCUPACION: Muestras en el FIFO de salida */
#define MEDIA_EXP_OCUPACION_OFS 0x0Cu
#define MEDIA_EXP_OCUPACION_VALOR_POS 0u
#define MEDIA_EXP_OCUPACION_VALOR_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define MEDIA_EXP_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MEDIA_EXP_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MEDIA_EXP_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un media_exp de esta versión; -1 si no */
int media_exp_comprueba(uintptr_t base);
uint32_t media_exp_ctrl_en(uintptr_t base);
void media_exp_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t media_exp_k_valor(uintptr_t base);
uint32_t media_exp_ocupacion_valor(uintptr_t base);

#endif
