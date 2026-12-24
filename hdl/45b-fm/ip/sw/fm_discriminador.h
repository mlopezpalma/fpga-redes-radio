/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 45b-fm: Discriminador de FM por arcotangente. Igual en cualquier procesador: solo cambia la base. */
#ifndef FM_DISCRIMINADOR_H
#define FM_DISCRIMINADOR_H
#include <stdint.h>

#define FM_DISCRIMINADOR_TAMANO 0x10u
#define FM_DISCRIMINADOR_ID 0x45B00100u

/* ID: Identificador: 45B, versión 1.0 */
#define FM_DISCRIMINADOR_ID_OFS 0x00u
#define FM_DISCRIMINADOR_ID_RESET 0x45B00100u

/* ESTADO: Estado del flujo de salida */
#define FM_DISCRIMINADOR_ESTADO_OFS 0x04u
#define FM_DISCRIMINADOR_ESTADO_OCUPACION_POS 0u
#define FM_DISCRIMINADOR_ESTADO_OCUPACION_MSK 0x0000001Fu
#define FM_DISCRIMINADOR_ESTADO_DESB_POS 8u
#define FM_DISCRIMINADOR_ESTADO_DESB_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define FM_DISCRIMINADOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define FM_DISCRIMINADOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define FM_DISCRIMINADOR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un fm_discriminador de esta versión; -1 si no */
int fm_discriminador_comprueba(uintptr_t base);
uint32_t fm_discriminador_estado_ocupacion(uintptr_t base);
uint32_t fm_discriminador_estado_desb(uintptr_t base);
void fm_discriminador_borra_estado_desb(uintptr_t base);

#endif
