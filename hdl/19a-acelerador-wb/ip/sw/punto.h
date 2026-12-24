/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 19a-acelerador-wb: Producto escalar int8 por Wishbone. Igual en cualquier procesador: solo cambia la base. */
#ifndef PUNTO_H
#define PUNTO_H
#include <stdint.h>

#define PUNTO_TAMANO 0x20u
#define PUNTO_ID 0x19A00100u

/* ID: Identificador: 19A, versión 1.0 */
#define PUNTO_ID_OFS 0x00u
#define PUNTO_ID_RESET 0x19A00100u

/* CTRL: Órdenes; se lee 0 */
#define PUNTO_CTRL_OFS 0x04u
#define PUNTO_CTRL_BORRA_POS 0u
#define PUNTO_CTRL_BORRA_MSK 0x00000001u

/* A: Cuatro int8 (byte 0 en 7:0) */
#define PUNTO_A_OFS 0x08u

/* B: Cuatro int8; escribirlo suma A0·B0+…+A3·B3 a ACC */
#define PUNTO_B_OFS 0x0Cu

/* ACC: Acumulador con signo (da la vuelta) */
#define PUNTO_ACC_OFS 0x10u

/* N: Escrituras de B desde el último borrado */
#define PUNTO_N_OFS 0x14u

/* DESPL: Desplazamiento de RES */
#define PUNTO_DESPL_OFS 0x18u
#define PUNTO_DESPL_VALOR_POS 0u
#define PUNTO_DESPL_VALOR_MSK 0x0000001Fu

/* RES: min(max(ACC >>> DESPL, 0), 127) */
#define PUNTO_RES_OFS 0x1Cu
#define PUNTO_RES_VALOR_POS 0u
#define PUNTO_RES_VALOR_MSK 0x000000FFu

/* acceso: base es la dirección del periférico para el procesador */
#define PUNTO_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define PUNTO_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define PUNTO_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un punto de esta versión; -1 si no */
int punto_comprueba(uintptr_t base);
void punto_dispara_ctrl_borra(uintptr_t base);
uint32_t punto_a_valor(uintptr_t base);
void punto_pon_a_valor(uintptr_t base, uint32_t v);
uint32_t punto_b_valor(uintptr_t base);
void punto_pon_b_valor(uintptr_t base, uint32_t v);
uint32_t punto_acc_valor(uintptr_t base);
uint32_t punto_n_valor(uintptr_t base);
uint32_t punto_despl_valor(uintptr_t base);
void punto_pon_despl_valor(uintptr_t base, uint32_t v);
uint32_t punto_res_valor(uintptr_t base);

#endif
