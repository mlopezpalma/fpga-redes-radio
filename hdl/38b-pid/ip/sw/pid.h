/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 38b-pid: PID en coma fija con antiwindup. Igual en cualquier procesador: solo cambia la base. */
#ifndef PID_H
#define PID_H
#include <stdint.h>

#define PID_TAMANO 0x20u
#define PID_ID 0x38B00100u

/* ID: Identificador: 38B, versión 1.0 */
#define PID_ID_OFS 0x00u
#define PID_ID_RESET 0x38B00100u

/* CTRL: Control */
#define PID_CTRL_OFS 0x04u
#define PID_CTRL_RESET 0x00000001u
#define PID_CTRL_AW_POS 0u
#define PID_CTRL_AW_MSK 0x00000001u

/* CONS: Consigna, con signo (unidades de la medida) */
#define PID_CONS_OFS 0x08u
#define PID_CONS_VALOR_POS 0u
#define PID_CONS_VALOR_MSK 0x0000FFFFu

/* KP: Ganancia proporcional, Q6.12 con signo */
#define PID_KP_OFS 0x0Cu
#define PID_KP_VALOR_POS 0u
#define PID_KP_VALOR_MSK 0x0003FFFFu

/* KI: Ganancia integral por muestra (Ki·T), Q6.12 con signo */
#define PID_KI_OFS 0x10u
#define PID_KI_VALOR_POS 0u
#define PID_KI_VALOR_MSK 0x0003FFFFu

/* KD: Ganancia derivativa por muestra (Kd/T), Q6.12 con signo */
#define PID_KD_OFS 0x14u
#define PID_KD_VALOR_POS 0u
#define PID_KD_VALOR_MSK 0x0003FFFFu

/* ESTADO: Estado del flujo de salida */
#define PID_ESTADO_OFS 0x18u
#define PID_ESTADO_OCUPACION_POS 0u
#define PID_ESTADO_OCUPACION_MSK 0x0000001Fu
#define PID_ESTADO_DESB_POS 8u
#define PID_ESTADO_DESB_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define PID_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define PID_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define PID_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un pid de esta versión; -1 si no */
int pid_comprueba(uintptr_t base);
uint32_t pid_ctrl_aw(uintptr_t base);
void pid_pon_ctrl_aw(uintptr_t base, uint32_t v);
uint32_t pid_cons_valor(uintptr_t base);
void pid_pon_cons_valor(uintptr_t base, uint32_t v);
uint32_t pid_kp_valor(uintptr_t base);
void pid_pon_kp_valor(uintptr_t base, uint32_t v);
uint32_t pid_ki_valor(uintptr_t base);
void pid_pon_ki_valor(uintptr_t base, uint32_t v);
uint32_t pid_kd_valor(uintptr_t base);
void pid_pon_kd_valor(uintptr_t base, uint32_t v);
uint32_t pid_estado_ocupacion(uintptr_t base);
uint32_t pid_estado_desb(uintptr_t base);
void pid_borra_estado_desb(uintptr_t base);

#endif
