/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 04a-coma-fija: Ganancia en coma fija Q1.15. Igual en cualquier procesador: solo cambia la base. */
#ifndef GANANCIA_Q_H
#define GANANCIA_Q_H
#include <stdint.h>

#define GANANCIA_Q_TAMANO 0x10u
#define GANANCIA_Q_ID 0x04A00100u

/* ID: Identificador: 04A, versión 1.0 */
#define GANANCIA_Q_ID_OFS 0x00u
#define GANANCIA_Q_ID_RESET 0x04A00100u

/* CTRL: Control */
#define GANANCIA_Q_CTRL_OFS 0x04u
#define GANANCIA_Q_CTRL_RESET 0x00000006u
#define GANANCIA_Q_CTRL_MODO_POS 0u
#define GANANCIA_Q_CTRL_MODO_MSK 0x00000003u
#define GANANCIA_Q_CTRL_SAT_POS 2u
#define GANANCIA_Q_CTRL_SAT_MSK 0x00000004u
#define GANANCIA_Q_CTRL_IRQ_EN_POS 3u
#define GANANCIA_Q_CTRL_IRQ_EN_MSK 0x00000008u

/* B: Factor b (Q1.15) */
#define GANANCIA_Q_B_OFS 0x08u
#define GANANCIA_Q_B_RESET 0x00007FFFu
#define GANANCIA_Q_B_VALOR_POS 0u
#define GANANCIA_Q_B_VALOR_MSK 0x0000FFFFu

/* ESTADO: Estado; DESB se borra escribiendo 1 */
#define GANANCIA_Q_ESTADO_OFS 0x0Cu
#define GANANCIA_Q_ESTADO_DESB_POS 0u
#define GANANCIA_Q_ESTADO_DESB_MSK 0x00000001u
#define GANANCIA_Q_ESTADO_OCUPACION_POS 8u
#define GANANCIA_Q_ESTADO_OCUPACION_MSK 0x00001F00u

/* acceso: base es la dirección del periférico para el procesador */
#define GANANCIA_Q_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define GANANCIA_Q_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define GANANCIA_Q_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un ganancia_q de esta versión; -1 si no */
int ganancia_q_comprueba(uintptr_t base);
uint32_t ganancia_q_ctrl_modo(uintptr_t base);
void ganancia_q_pon_ctrl_modo(uintptr_t base, uint32_t v);
uint32_t ganancia_q_ctrl_sat(uintptr_t base);
void ganancia_q_pon_ctrl_sat(uintptr_t base, uint32_t v);
uint32_t ganancia_q_ctrl_irq_en(uintptr_t base);
void ganancia_q_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t ganancia_q_b_valor(uintptr_t base);
void ganancia_q_pon_b_valor(uintptr_t base, uint32_t v);
uint32_t ganancia_q_estado_desb(uintptr_t base);
void ganancia_q_borra_estado_desb(uintptr_t base);
uint32_t ganancia_q_estado_ocupacion(uintptr_t base);

#endif
