/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 40a-complementario: Filtro complementario de inclinación. Igual en cualquier procesador: solo cambia la base. */
#ifndef COMPLEMENTARIO_H
#define COMPLEMENTARIO_H
#include <stdint.h>

#define COMPLEMENTARIO_TAMANO 0x10u
#define COMPLEMENTARIO_ID 0x40A00100u

/* ID: Identificador: 40A, versión 1.0 */
#define COMPLEMENTARIO_ID_OFS 0x00u
#define COMPLEMENTARIO_ID_RESET 0x40A00100u

/* B0: Sesgo calibrado del giróscopo (LSB, con signo) */
#define COMPLEMENTARIO_B0_OFS 0x04u
#define COMPLEMENTARIO_B0_VALOR_POS 0u
#define COMPLEMENTARIO_B0_VALOR_MSK 0x0000FFFFu

/* ESTADO: Estado del flujo de salida */
#define COMPLEMENTARIO_ESTADO_OFS 0x08u
#define COMPLEMENTARIO_ESTADO_OCUPACION_POS 0u
#define COMPLEMENTARIO_ESTADO_OCUPACION_MSK 0x0000001Fu
#define COMPLEMENTARIO_ESTADO_DESB_POS 8u
#define COMPLEMENTARIO_ESTADO_DESB_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define COMPLEMENTARIO_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define COMPLEMENTARIO_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define COMPLEMENTARIO_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un complementario de esta versión; -1 si no */
int complementario_comprueba(uintptr_t base);
uint32_t complementario_b0_valor(uintptr_t base);
void complementario_pon_b0_valor(uintptr_t base, uint32_t v);
uint32_t complementario_estado_ocupacion(uintptr_t base);
uint32_t complementario_estado_desb(uintptr_t base);
void complementario_borra_estado_desb(uintptr_t base);

#endif
