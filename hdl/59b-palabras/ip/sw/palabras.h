/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 59b-palabras: Palabras clave con la red densa de 53a. Igual en cualquier procesador: solo cambia la base. */
#ifndef PALABRAS_H
#define PALABRAS_H
#include <stdint.h>

#define PALABRAS_TAMANO 0x20u
#define PALABRAS_ID 0x59B00100u

/* ID: Identificador: 59B, versión 1.0 */
#define PALABRAS_ID_OFS 0x00u
#define PALABRAS_ID_RESET 0x59B00100u

/* FORMA: Forma de la red */
#define PALABRAS_FORMA_OFS 0x04u
#define PALABRAS_FORMA_RESET 0x06200180u
#define PALABRAS_FORMA_N0_POS 0u
#define PALABRAS_FORMA_N0_MSK 0x0000FFFFu
#define PALABRAS_FORMA_N1_POS 16u
#define PALABRAS_FORMA_N1_MSK 0x00FF0000u
#define PALABRAS_FORMA_N2_POS 24u
#define PALABRAS_FORMA_N2_MSK 0xFF000000u

/* CTRL: Control */
#define PALABRAS_CTRL_OFS 0x08u
#define PALABRAS_CTRL_IRQ_EN_POS 0u
#define PALABRAS_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define PALABRAS_ESTADO_OFS 0x0Cu
#define PALABRAS_ESTADO_RES_POS 0u
#define PALABRAS_ESTADO_RES_MSK 0x00000001u
#define PALABRAS_ESTADO_DESB_POS 1u
#define PALABRAS_ESTADO_DESB_MSK 0x00000002u
#define PALABRAS_ESTADO_LISTO_POS 2u
#define PALABRAS_ESTADO_LISTO_MSK 0x00000004u

/* OCUPACION: Resultados en el FIFO de salida */
#define PALABRAS_OCUPACION_OFS 0x10u
#define PALABRAS_OCUPACION_VALOR_POS 0u
#define PALABRAS_OCUPACION_VALOR_MSK 0x00000007u

/* acceso: base es la dirección del periférico para el procesador */
#define PALABRAS_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define PALABRAS_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define PALABRAS_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un palabras de esta versión; -1 si no */
int palabras_comprueba(uintptr_t base);
uint32_t palabras_forma_n0(uintptr_t base);
uint32_t palabras_forma_n1(uintptr_t base);
uint32_t palabras_forma_n2(uintptr_t base);
uint32_t palabras_ctrl_irq_en(uintptr_t base);
void palabras_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t palabras_estado_res(uintptr_t base);
void palabras_borra_estado_res(uintptr_t base);
uint32_t palabras_estado_desb(uintptr_t base);
void palabras_borra_estado_desb(uintptr_t base);
uint32_t palabras_estado_listo(uintptr_t base);
uint32_t palabras_ocupacion_valor(uintptr_t base);

#endif
