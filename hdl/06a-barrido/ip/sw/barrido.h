/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 06a-barrido: Barrido de LED con pausa. Igual en cualquier procesador: solo cambia la base. */
#ifndef BARRIDO_H
#define BARRIDO_H
#include <stdint.h>

#define BARRIDO_TAMANO 0x10u
#define BARRIDO_ID 0x06A00100u

/* ID: Identificador: 06A, versión 1.0 */
#define BARRIDO_ID_OFS 0x00u
#define BARRIDO_ID_RESET 0x06A00100u

/* CTRL: Control */
#define BARRIDO_CTRL_OFS 0x04u
#define BARRIDO_CTRL_EN_POS 0u
#define BARRIDO_CTRL_EN_MSK 0x00000001u

/* ESTADO: Estado */
#define BARRIDO_ESTADO_OFS 0x08u
#define BARRIDO_ESTADO_LED_POS 0u
#define BARRIDO_ESTADO_LED_MSK 0x0000003Fu
#define BARRIDO_ESTADO_PAUSA_POS 8u
#define BARRIDO_ESTADO_PAUSA_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define BARRIDO_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define BARRIDO_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define BARRIDO_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un barrido de esta versión; -1 si no */
int barrido_comprueba(uintptr_t base);
uint32_t barrido_ctrl_en(uintptr_t base);
void barrido_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t barrido_estado_led(uintptr_t base);
uint32_t barrido_estado_pausa(uintptr_t base);

#endif
