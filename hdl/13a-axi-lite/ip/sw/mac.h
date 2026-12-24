/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 13a-axi-lite: Multiplicador-acumulador AXI4-Lite. Igual en cualquier procesador: solo cambia la base. */
#ifndef MAC_H
#define MAC_H
#include <stdint.h>

#define MAC_TAMANO 0x20u
#define MAC_ID 0x13A00100u

/* ID: Identificador: 13A, versión 1.0 */
#define MAC_ID_OFS 0x00u
#define MAC_ID_RESET 0x13A00100u

/* CTRL: Órdenes; se lee 0 */
#define MAC_CTRL_OFS 0x04u
#define MAC_CTRL_ACUMULA_POS 0u
#define MAC_CTRL_ACUMULA_MSK 0x00000001u
#define MAC_CTRL_BORRA_POS 1u
#define MAC_CTRL_BORRA_MSK 0x00000002u

/* A: Operando A; el producto usa A[15:0] con signo */
#define MAC_A_OFS 0x08u

/* B: Operando B; el producto usa B[15:0] con signo */
#define MAC_B_OFS 0x0Cu

/* PROD: A[15:0]·B[15:0] con signo */
#define MAC_PROD_OFS 0x10u

/* ACC: Acumulador (da la vuelta) */
#define MAC_ACC_OFS 0x14u

/* N: Productos acumulados desde el último borrado */
#define MAC_N_OFS 0x18u

/* acceso: base es la dirección del periférico para el procesador */
#define MAC_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MAC_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MAC_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un mac de esta versión; -1 si no */
int mac_comprueba(uintptr_t base);
void mac_dispara_ctrl_acumula(uintptr_t base);
void mac_dispara_ctrl_borra(uintptr_t base);
uint32_t mac_a_valor(uintptr_t base);
void mac_pon_a_valor(uintptr_t base, uint32_t v);
uint32_t mac_b_valor(uintptr_t base);
void mac_pon_b_valor(uintptr_t base, uint32_t v);
uint32_t mac_prod_valor(uintptr_t base);
uint32_t mac_acc_valor(uintptr_t base);
uint32_t mac_n_valor(uintptr_t base);

#endif
