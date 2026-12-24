/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 08b-producto-q: Producto Q1.15 con redondeo a par y saturación. Igual en cualquier procesador: solo cambia la base. */
#ifndef PRODUCTO_Q_H
#define PRODUCTO_Q_H
#include <stdint.h>

#define PRODUCTO_Q_TAMANO 0x20u
#define PRODUCTO_Q_ID 0x08B00100u

/* ID: Identificador: 08B, versión 1.0 */
#define PRODUCTO_Q_ID_OFS 0x00u
#define PRODUCTO_Q_ID_RESET 0x08B00100u

/* CTRL: Control */
#define PRODUCTO_Q_CTRL_OFS 0x04u
#define PRODUCTO_Q_CTRL_EN_POS 0u
#define PRODUCTO_Q_CTRL_EN_MSK 0x00000001u

/* FORMA: Formato */
#define PRODUCTO_Q_FORMA_OFS 0x08u
#define PRODUCTO_Q_FORMA_RESET 0x00000F10u
#define PRODUCTO_Q_FORMA_W_POS 0u
#define PRODUCTO_Q_FORMA_W_MSK 0x000000FFu
#define PRODUCTO_Q_FORMA_F_POS 8u
#define PRODUCTO_Q_FORMA_F_MSK 0x0000FF00u

/* A: Factor a (Q1.15) */
#define PRODUCTO_Q_A_OFS 0x0Cu
#define PRODUCTO_Q_A_VALOR_POS 0u
#define PRODUCTO_Q_A_VALOR_MSK 0x0000FFFFu

/* B: Factor b (Q1.15) */
#define PRODUCTO_Q_B_OFS 0x10u
#define PRODUCTO_Q_B_VALOR_POS 0u
#define PRODUCTO_Q_B_VALOR_MSK 0x0000FFFFu

/* Y: Producto a·b redondeado y saturado (Q1.15) */
#define PRODUCTO_Q_Y_OFS 0x14u
#define PRODUCTO_Q_Y_VALOR_POS 0u
#define PRODUCTO_Q_Y_VALOR_MSK 0x0000FFFFu

/* acceso: base es la dirección del periférico para el procesador */
#define PRODUCTO_Q_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define PRODUCTO_Q_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define PRODUCTO_Q_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un producto_q de esta versión; -1 si no */
int producto_q_comprueba(uintptr_t base);
uint32_t producto_q_ctrl_en(uintptr_t base);
void producto_q_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t producto_q_forma_w(uintptr_t base);
uint32_t producto_q_forma_f(uintptr_t base);
uint32_t producto_q_a_valor(uintptr_t base);
void producto_q_pon_a_valor(uintptr_t base, uint32_t v);
uint32_t producto_q_b_valor(uintptr_t base);
void producto_q_pon_b_valor(uintptr_t base, uint32_t v);
uint32_t producto_q_y_valor(uintptr_t base);

#endif
