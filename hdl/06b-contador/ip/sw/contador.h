/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 06b-contador: Contador libre de W bits. Igual en cualquier procesador: solo cambia la base. */
#ifndef CONTADOR_H
#define CONTADOR_H
#include <stdint.h>

#define CONTADOR_TAMANO 0x10u
#define CONTADOR_ID 0x06B00100u

/* ID: Identificador: 06B, versión 1.0 */
#define CONTADOR_ID_OFS 0x00u
#define CONTADOR_ID_RESET 0x06B00100u

/* CTRL: Control */
#define CONTADOR_CTRL_OFS 0x04u
#define CONTADOR_CTRL_EN_POS 0u
#define CONTADOR_CTRL_EN_MSK 0x00000001u

/* ESTADO: Estado */
#define CONTADOR_ESTADO_OFS 0x08u
#define CONTADOR_ESTADO_ALTO_POS 0u
#define CONTADOR_ESTADO_ALTO_MSK 0x00000001u

/* acceso: base es la dirección del periférico para el procesador */
#define CONTADOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CONTADOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CONTADOR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un contador de esta versión; -1 si no */
int contador_comprueba(uintptr_t base);
uint32_t contador_ctrl_en(uintptr_t base);
void contador_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t contador_estado_alto(uintptr_t base);

#endif
