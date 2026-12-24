/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 52a-sistolico: Array sistólico 4 × 4 de enteros de 8 bits. Igual en cualquier procesador: solo cambia la base. */
#ifndef SISTOLICO_H
#define SISTOLICO_H
#include <stdint.h>

#define SISTOLICO_TAMANO 0x20u
#define SISTOLICO_ID 0x52A00100u

/* ID: Identificador: 52A, versión 1.0 */
#define SISTOLICO_ID_OFS 0x00u
#define SISTOLICO_ID_RESET 0x52A00100u

/* FORMA: Forma del array */
#define SISTOLICO_FORMA_OFS 0x04u
#define SISTOLICO_FORMA_RESET 0x00180804u
#define SISTOLICO_FORMA_N_POS 0u
#define SISTOLICO_FORMA_N_MSK 0x000000FFu
#define SISTOLICO_FORMA_W_POS 8u
#define SISTOLICO_FORMA_W_MSK 0x0000FF00u
#define SISTOLICO_FORMA_ACC_POS 16u
#define SISTOLICO_FORMA_ACC_MSK 0x00FF0000u

/* CTRL: Control */
#define SISTOLICO_CTRL_OFS 0x08u
#define SISTOLICO_CTRL_IRQ_EN_POS 0u
#define SISTOLICO_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define SISTOLICO_ESTADO_OFS 0x0Cu
#define SISTOLICO_ESTADO_C_POS 0u
#define SISTOLICO_ESTADO_C_MSK 0x00000001u
#define SISTOLICO_ESTADO_DESB_POS 1u
#define SISTOLICO_ESTADO_DESB_MSK 0x00000002u

/* OCUPACION: Matrices en el FIFO de salida */
#define SISTOLICO_OCUPACION_OFS 0x10u
#define SISTOLICO_OCUPACION_VALOR_POS 0u
#define SISTOLICO_OCUPACION_VALOR_MSK 0x00000007u

/* acceso: base es la dirección del periférico para el procesador */
#define SISTOLICO_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define SISTOLICO_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define SISTOLICO_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un sistolico de esta versión; -1 si no */
int sistolico_comprueba(uintptr_t base);
uint32_t sistolico_forma_n(uintptr_t base);
uint32_t sistolico_forma_w(uintptr_t base);
uint32_t sistolico_forma_acc(uintptr_t base);
uint32_t sistolico_ctrl_irq_en(uintptr_t base);
void sistolico_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t sistolico_estado_c(uintptr_t base);
void sistolico_borra_estado_c(uintptr_t base);
uint32_t sistolico_estado_desb(uintptr_t base);
void sistolico_borra_estado_desb(uintptr_t base);
uint32_t sistolico_ocupacion_valor(uintptr_t base);

#endif
